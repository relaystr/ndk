import 'dart:async';

import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/request_coordinator.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/request_pipeline.dart';
import 'package:ndk_core/domain_layer/entities/request_pipeline/request_pipeline_entities.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/routing_policy.dart';
import 'package:test/test.dart';

RequestDescriptor _request() => RequestDescriptor(
  requestId: 'r1',
  name: null,
  kind: RequestKind.query,
  filters: [
    Filter(kinds: const [1]),
  ],
  explicitRelays: const ['wss://a'],
  hintedRelays: null,
  cacheRead: false,
  cacheWrite: false,
  closeOnEOSE: true,
  timeoutDuration: null,
  desiredCoverage: 1,
  auth: null,
);

ExecutionPlan _plan(String version, {required bool followUp}) => ExecutionPlan(
  planVersion: version,
  requestId: 'r1',
  subrequests: [
    PlannedSubrequest(
      index: 1,
      total: 1,
      targetRelay: 'wss://a',
      filters: [
        Filter(kinds: const [1]),
      ],
    ),
  ],
  completionContract: CompletionContract.queryDefault(expectedSubrequests: 1),
  reason: followUp ? 'follow-up' : null,
);

CoordinatorResult _result(
  ExecutionPlan plan,
  CoordinatorResultKind kind, {
  String? message,
}) => CoordinatorResult(
  requestId: 'r1',
  planVersion: plan.planVersion,
  subrequestIndex: 1,
  subrequestTotal: 1,
  relayUrl: 'wss://a',
  kind: kind,
  message: message,
);

/// Policy that awaits routing data asynchronously and answers a collector
/// replan with a concrete follow-up plan.
class _FollowUpPolicy extends RoutingPolicy {
  @override
  Stream<PlanningOutput> route(Stream<PlanningInput> inputs) async* {
    await for (final input in inputs) {
      await Future<void>.delayed(Duration.zero);
      if (input is InitialPlanningInput) {
        yield PlanProduced(_plan('r1:v1:initial', followUp: false));
      } else if (input is ReplanPlanningInput) {
        yield PlanProduced(
          _plan('r1:v2:followup', followUp: true),
          replan: input.replan,
        );
      }
    }
  }
}

class _RecordingCoordinator implements RequestCoordinator {
  final PipelineSinks sinks;
  final plans = <ExecutionPlan>[];
  final tornDown = <String>[];
  var disposeCount = 0;

  _RecordingCoordinator(this.sinks);

  @override
  void registerRequest(RequestDescriptor request) {}

  @override
  Future<void> execute(ExecutionPlan plan) async {
    plans.add(plan);
    await Future<void>.delayed(Duration.zero);
    if (plan.reason == null) {
      sinks.pushResult(
        _result(plan, CoordinatorResultKind.error, message: 'relay died'),
      );
    } else {
      sinks.pushResult(_result(plan, CoordinatorResultKind.eose));
    }
  }

  @override
  Future<void> teardown(String requestId, {String? reason}) async {
    tornDown.add(requestId);
  }

  @override
  void dispose() {
    disposeCount++;
  }
}

void main() {
  test(
    'collector replan flows back through routing and produces a follow-up plan',
    () async {
      _RecordingCoordinator? coordinator;
      final pipeline = RequestPipeline(
        routingPolicy: _FollowUpPolicy(),
        coordinatorFactory: (sinks, request) {
          coordinator = _RecordingCoordinator(sinks);
          return coordinator!;
        },
      );

      final handle = pipeline.start(_request());
      final planEvents = handle.plans.toList();
      final resultEvents = handle.coordinatorResults.toList();
      final directiveEvents = handle.directives.toList();
      final replanEvents = handle.replanRequests.toList();
      final terminalEvents = handle.terminals.toList();
      final userEvents = handle.stream.toList();

      final terminals = await terminalEvents.timeout(
        const Duration(seconds: 3),
      );
      final plans = await planEvents;
      final results = await resultEvents;
      final directives = await directiveEvents;
      final replans = await replanEvents;
      final delivered = await userEvents;

      expect(terminals, hasLength(1));
      expect(terminals.single.kind, TerminalKind.completed);
      expect(plans.map((p) => p.planVersion), [
        'r1:v1:initial',
        'r1:v2:followup',
      ]);
      expect(results.map((r) => r.kind), [
        CoordinatorResultKind.error,
        CoordinatorResultKind.eose,
      ]);
      expect(replans, hasLength(1));
      expect(replans.single.fromPlanVersion, 'r1:v1:initial');
      expect(replans.single.reason, 'relay died');
      expect(
        directives.whereType<ApplyPlanDirective>().map(
          (d) => d.plan.planVersion,
        ),
        ['r1:v1:initial', 'r1:v2:followup'],
      );
      expect(directives.last, isA<TeardownDirective>());
      expect(delivered, isEmpty);
      expect(coordinator!.plans.map((p) => p.planVersion), [
        'r1:v1:initial',
        'r1:v2:followup',
      ]);
      // Teardown is emitted by the collector and defensively repeated by the
      // pipeline; coordinators treat it as idempotent.
      expect(coordinator!.tornDown, isNotEmpty);
      expect(coordinator!.tornDown, everyElement(equals('r1')));
      expect(
        handle.trace.entries.map((e) => e.type),
        contains('FollowUpResolvedNonComplete'),
      );
      expect(handle.isTerminal(), isTrue);
    },
  );

  test(
    'PlanNotProduced replan resolves the obligation and completes',
    () async {
      _RecordingCoordinator? coordinator;
      final pipeline = RequestPipeline(
        routingPolicy: SimpleRoutingPolicy(defaultRelays: const ['wss://a']),
        coordinatorFactory: (sinks, request) {
          coordinator = _RecordingCoordinator(sinks);
          return coordinator!;
        },
      );

      final handle = pipeline.start(_request());
      final planEvents = handle.plans.toList();
      final replanEvents = handle.replanRequests.toList();
      final terminalEvents = handle.terminals.toList();

      final firstReplan = await handle.replanRequests.first.timeout(
        const Duration(seconds: 3),
      );
      expect(firstReplan.fromPlanVersion, 'r1:v1:initial');

      final terminals = await terminalEvents.timeout(
        const Duration(seconds: 3),
      );
      final plans = await planEvents;
      final replans = await replanEvents;

      expect(replans, hasLength(1));
      expect(plans, hasLength(1));
      expect(plans.single.planVersion, 'r1:v1:initial');
      expect(terminals, hasLength(1));
      expect(terminals.single.kind, TerminalKind.completed);
      expect(handle.isTerminal(), isTrue);
      // Teardown is emitted by the collector and defensively repeated by the
      // pipeline; coordinators treat it as idempotent.
      expect(coordinator!.tornDown, isNotEmpty);
      expect(coordinator!.tornDown, everyElement(equals('r1')));
      // The pipeline must release coordinator-lifetime resources (e.g. pool
      // listeners) once the request terminates.
      expect(coordinator!.disposeCount, 1);
    },
  );
}
