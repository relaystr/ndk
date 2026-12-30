import 'dart:async';

import 'package:ndk_core/ndk_core.dart';
import 'package:test/test.dart';

class _NextRelayPolicy implements BroadcastRoutingPolicy {
  @override
  Stream<BroadcastPlanningOutput> route(
    Stream<BroadcastPlanningInput> inputs,
  ) async* {
    await for (final input in inputs) {
      final candidates = switch (input) {
        InitialBroadcastPlanningInput() => ['wss://first.test'],
        FollowUpBroadcastPlanningInput(:final attemptedRelays) => [
          for (final url in ['wss://first.test', 'wss://second.test'])
            if (!attemptedRelays.contains(url)) url,
        ],
      };
      if (input is FollowUpBroadcastPlanningInput && candidates.isEmpty) {
        yield BroadcastPlanNotProduced(input);
        continue;
      }
      yield BroadcastPlanProduced(
        BroadcastPlan(
          broadcastId: input.broadcast.broadcastId,
          planVersion: candidates.join(),
          origin: BroadcastPlanOrigin.gossip,
          targets: [
            for (final url in candidates)
              BroadcastTarget(
                relayUrl: url,
                reasons: const [
                  BroadcastTargetReason(BroadcastTargetRole.inbox),
                ],
              ),
          ],
        ),
      );
    }
  }
}

void main() {
  final event = Nip01Event(
    pubKey: 'a' * 64,
    kind: 1,
    tags: const [],
    content: 'hi',
    sig: 'b' * 128,
  );

  InitialBroadcastPlanningInput initial({
    Iterable<String>? explicit,
    RequestTrace? trace,
  }) => InitialBroadcastPlanningInput(
    broadcast: BroadcastDescriptor(
      broadcastId: 'b1',
      event: event,
      explicitRelays: explicit,
    ),
    trace: trace ?? RequestTrace(),
  );

  FollowUpBroadcastPlanningInput followUp(
    BroadcastPlan plan, {
    Set<String>? attempted,
    RequestTrace? trace,
  }) => FollowUpBroadcastPlanningInput(
    broadcast: initial().broadcast,
    trace: trace ?? RequestTrace(),
    fromPlanVersion: plan.planVersion,
    failedTarget: plan.targets.values.first,
    outcome: const RelayPublishOutcome(RelayPublishStatus.timedOut),
    attemptedRelays: attempted ?? plan.targets.keys,
  );

  Future<BroadcastPlan> planFor(
    BroadcastRoutingPolicy policy,
    BroadcastPlanningInput input,
  ) async {
    final output = await policy.route(Stream.value(input)).single;
    return (output as BroadcastPlanProduced).plan;
  }

  group('direct policy', () {
    final policy = DirectBroadcastRoutingPolicy(
      defaultRelays: ['wss://d1.test', 'wss://d2.test', 'wss://D1.test/'],
    );

    test('uses the configured relays when the caller names none', () async {
      final plan = await planFor(policy, initial());

      expect(plan.broadcastId, 'b1');
      expect(plan.origin, BroadcastPlanOrigin.configured);
      expect(plan.targets.keys, ['wss://d1.test', 'wss://d2.test']);
      expect(plan.targets.values.first.reasons, {
        const BroadcastTargetReason(BroadcastTargetRole.configured),
      });
    });

    test('explicit relays replace the configured ones', () async {
      final plan = await planFor(
        policy,
        initial(explicit: ['wss://mine.test', 'not a relay']),
      );

      expect(plan.origin, BroadcastPlanOrigin.explicit);
      expect(plan.targets.keys, ['wss://mine.test']);
      expect(plan.targets.values.single.reasons, {
        const BroadcastTargetReason(BroadcastTargetRole.explicit),
      });
      expect(plan.skipped.single.reason, BroadcastSkipReason.invalidUrl);
    });

    for (final (name, relays) in [
      ('empty', <String>[]),
      ('wholly invalid', ['nope', 'https://web.test']),
    ]) {
      test('$name explicit relays give no target', () async {
        final plan = await planFor(policy, initial(explicit: relays));
        expect(plan.origin, BroadcastPlanOrigin.explicit);
        expect(plan.targets, isEmpty);
        expect(plan.skipped, hasLength(relays.length));
      });
    }

    test('never adds a relay for a failed target', () async {
      final trace = RequestTrace();
      final plan = await planFor(policy, initial());
      final input = followUp(plan, trace: trace);
      final output = await policy.route(Stream.value(input)).single;

      expect(output, isA<BroadcastPlanNotProduced>());
      expect((output as BroadcastPlanNotProduced).followUp, same(input));
      expect(trace.entries.single.data['outcome'], 'timedOut');
    });

    test('each plan has its own version', () async {
      final first = await planFor(policy, initial());
      final second = await planFor(policy, initial());
      expect(first.planVersion, isNot(second.planVersion));
    });
  });

  test('a policy can offer another relay, then run out', () async {
    final inputs = StreamController<BroadcastPlanningInput>();
    final outputs = StreamIterator(_NextRelayPolicy().route(inputs.stream));

    inputs.add(initial());
    expect(await outputs.moveNext(), isTrue);
    final first = (outputs.current as BroadcastPlanProduced).plan;
    expect(first.targets.keys, ['wss://first.test']);

    inputs.add(followUp(first));
    expect(await outputs.moveNext(), isTrue);
    final second = (outputs.current as BroadcastPlanProduced).plan;
    expect(second.targets.keys, ['wss://second.test']);

    inputs.add(
      followUp(
        second,
        attempted: {...first.targets.keys, ...second.targets.keys},
      ),
    );
    expect(await outputs.moveNext(), isTrue);
    expect(outputs.current, isA<BroadcastPlanNotProduced>());

    unawaited(inputs.close());
    expect(await outputs.moveNext(), isFalse);
  });
}
