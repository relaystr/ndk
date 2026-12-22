import 'dart:async';

import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/entities/request_pipeline/request_pipeline_entities.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/routing_policy.dart';
import 'package:test/test.dart';

void main() {
  RequestDescriptor req({
    Iterable<String>? explicit,
    Iterable<String>? hinted,
    RequestKind kind = RequestKind.query,
  }) => RequestDescriptor(
    requestId: 'r1',
    name: null,
    kind: kind,
    filters: [
      Filter(kinds: const [1]),
    ],
    explicitRelays: explicit,
    hintedRelays: hinted,
    cacheRead: false,
    cacheWrite: false,
    closeOnEOSE: true,
    timeoutDuration: const Duration(seconds: 5),
    desiredCoverage: 1,
    auth: null,
  );

  test('explicit relays take precedence and are indexed 1..N', () async {
    final policy = SimpleRoutingPolicy(defaultRelays: const ['wss://d']);
    final plan = await policy.planOnce(
      request: req(
        explicit: const ['wss://a', 'wss://b'],
        hinted: const ['wss://h'],
      ),
      cache: const CacheLookupResult(hits: []),
      trace: RequestTrace(),
    );

    expect(plan.expectedSubrequestCount, 2);
    expect(plan.subrequests.map((s) => s.targetRelay).toList(), [
      'wss://a',
      'wss://b',
    ]);
    expect(plan.subrequests[0].index, 1);
    expect(plan.subrequests[0].total, 2);
    expect(plan.subrequests[1].index, 2);
  });

  test('falls back to hinted relays when no explicit', () async {
    final policy = SimpleRoutingPolicy(defaultRelays: const ['wss://d']);
    final plan = await policy.planOnce(
      request: req(hinted: const ['wss://h1', 'wss://h2']),
      cache: const CacheLookupResult(hits: []),
      trace: RequestTrace(),
    );
    expect(plan.subrequests.map((s) => s.targetRelay).toList(), [
      'wss://h1',
      'wss://h2',
    ]);
  });

  test('falls back to defaults when no explicit or hinted', () async {
    final policy = SimpleRoutingPolicy(
      defaultRelays: const ['wss://d1', 'wss://d2'],
    );
    final plan = await policy.planOnce(
      request: req(),
      cache: const CacheLookupResult(hits: []),
      trace: RequestTrace(),
    );
    expect(plan.subrequests.map((s) => s.targetRelay).toList(), [
      'wss://d1',
      'wss://d2',
    ]);
  });

  test('attaches per-hook done policies and overall criteria', () async {
    final policy = SimpleRoutingPolicy(defaultRelays: const ['wss://d']);
    final plan = await policy.planOnce(
      request: req(explicit: const ['wss://a']),
      cache: const CacheLookupResult(hits: []),
      trace: RequestTrace(),
    );
    final c = plan.completionContract;
    expect(c.policyFor(HookType.onErr).requireFollowUpOnNonComplete, isTrue);
    expect(c.overall, OverallDoneCriteria.allAccountedAndNoPendingFollowUp);
  });

  test(
    'route stream handles replan triggers without a follow-up plan',
    () async {
      final trace = RequestTrace();
      final policy = SimpleRoutingPolicy(defaultRelays: const ['wss://d']);
      final controller = StreamController<PlanningInput>();
      final outputs = policy.route(controller.stream).take(2).toList();

      controller.add(
        InitialPlanningInput(
          request: req(),
          cache: const CacheLookupResult(hits: []),
          trace: trace,
        ),
      );
      controller.add(
        ReplanPlanningInput(
          request: req(),
          replan: const ReplanRequest(
            requestId: 'r1',
            fromPlanVersion: 'r1:v1:initial',
            reason: 'relay error',
            subrequestIndex: 1,
            relayUrl: 'wss://d',
          ),
          trace: trace,
        ),
      );
      await controller.close();

      final emitted = await outputs;
      expect(emitted[0], isA<PlanProduced>());
      expect(emitted[1], isA<PlanNotProduced>());
    },
  );
}
