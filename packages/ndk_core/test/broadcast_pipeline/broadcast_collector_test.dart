import 'package:ndk_core/ndk_core.dart';
import 'package:test/test.dart';

const _a = 'wss://a.test';
const _b = 'wss://b.test';
const _c = 'wss://c.test';

const _accepted = RelayPublishOutcome(RelayPublishStatus.accepted);
const _rejected = RelayPublishOutcome(
  RelayPublishStatus.rejected,
  message: 'blocked: no',
);
const _notSent = RelayPublishOutcome(
  RelayPublishStatus.notSent,
  message: 'could not connect',
);

void main() {
  BroadcastPlan plan(List<String> urls) => BroadcastPlan(
    broadcastId: 'b1',
    planVersion: 'v1',
    origin: BroadcastPlanOrigin.gossip,
    targets: [
      for (final url in urls)
        BroadcastTarget(
          relayUrl: url,
          reasons: const [BroadcastTargetReason(BroadcastTargetRole.outbox)],
        ),
    ],
  );

  BroadcastCollector collector({
    double percent = 1,
    List<String>? explicitRelays,
  }) => BroadcastCollector(
    considerDonePercent: percent,
    explicitRelays: explicitRelays,
  );

  test('reports every change and ends with the last target', () async {
    final subject = collector();
    final updates = subject.updates.toList();
    subject.planProduced(plan([_a, _b]));

    expect(subject.resolve(_a, _accepted), isFalse);
    expect(subject.isDone, isFalse);
    subject.resolve(_b, _accepted);

    expect(subject.isDone, isTrue);
    expect(subject.isSettled, isTrue);
    final emitted = await updates;
    expect(emitted, hasLength(2));
    expect(emitted.first.map((r) => (r.relayUrl, r.okReceived)), [
      (_a, true),
      (_b, false),
    ]);
    expect(await subject.done, emitted.last);
  });

  test('outcomes keep the legacy response shape', () async {
    final subject = collector()..planProduced(plan([_a, _b, _c]));
    subject
      ..resolve(_a, _accepted)
      ..resolve(_b, _rejected)
      ..resolve(_c, _notSent)
      ..planNotProduced()
      ..planNotProduced();

    expect(
      (await subject.done).map(
        (r) => (r.relayUrl, r.okReceived, r.broadcastSuccessful, r.msg),
      ),
      [
        (_a, true, true, ''),
        (_b, true, false, 'blocked: no'),
        (_c, false, false, 'could not connect'),
      ],
    );
  });

  test('a failed target keeps the broadcast open for its follow-up', () async {
    final subject = collector()..planProduced(plan([_a]));

    expect(subject.resolve(_a, _notSent), isTrue);
    expect(subject.isDone, isFalse);

    final added = subject.planProduced(plan([_a, _b]));
    expect(added.map((target) => target.relayUrl), [_b]);
    expect(subject.isDone, isFalse);
    expect(subject.attemptedRelays, {_a, _b});

    subject.resolve(_b, _accepted);
    expect((await subject.done).map((r) => r.broadcastSuccessful), [
      false,
      true,
    ]);
  });

  test('early completion counts answers and leaves the rest pending', () async {
    final subject = collector(percent: 0.5)..planProduced(plan([_a, _b, _c]));

    expect(subject.resolve(_a, _notSent), isTrue);
    subject.planNotProduced();
    expect(subject.isDone, isFalse);
    expect(subject.resolve(_b, _rejected), isTrue);
    subject.planNotProduced();
    expect(subject.isDone, isFalse);
    subject.resolve(_c, _accepted);
    expect(subject.isDone, isTrue);

    final early = collector(percent: 0.3)..planProduced(plan([_a, _b, _c]));
    expect(early.resolve(_a, _rejected), isFalse);
    expect(early.isDone, isTrue);
    expect(early.isSettled, isFalse);
    final pending = (await early.done).last;
    expect(
      (pending.okReceived, pending.broadcastSuccessful, pending.msg),
      (false, false, ''),
    );

    expect(early.resolve(_b, _notSent), isFalse);
    expect(early.resolve(_c, _accepted), isFalse);
    expect(early.isSettled, isTrue);
  });

  test('a plan without targets completes with an empty list', () async {
    final subject = collector();
    final updates = subject.updates.toList();
    subject.planProduced(plan([]));
    expect(await subject.done, isEmpty);
    expect(await updates, [isEmpty]);
  });

  test('a plan cannot go beyond the explicit relays', () {
    final subject = collector(explicitRelays: ['wss://A.test/']);
    final added = subject.planProduced(plan([_a, _b]));
    expect(added.map((target) => target.relayUrl), [_a]);
    expect(subject.attemptedRelays, {_a});

    final none = collector(explicitRelays: []);
    expect(none.planProduced(plan([_a])), isEmpty);
    expect(none.isDone, isTrue);
  });

  test('unknown relays and second outcomes are ignored', () async {
    final subject = collector()..planProduced(plan([_a, _b]));
    expect(subject.resolve(_c, _notSent), isFalse);
    subject
      ..resolve(_a, _accepted)
      ..resolve(_a, _rejected)
      ..resolve(_b, _accepted);
    expect((await subject.done).every((r) => r.broadcastSuccessful), isTrue);
  });

  test('expiring reports what is known', () async {
    final subject = collector()..planProduced(plan([_a, _b]));
    subject
      ..resolve(_a, _accepted)
      ..expire()
      ..expire();
    expect((await subject.done).map((r) => (r.okReceived, r.msg)), [
      (true, ''),
      (false, 'timed out waiting for the relay'),
    ]);
    expect(subject.planProduced(plan([_c])), isEmpty);
  });

  test('planning that ends without a plan fails', () async {
    await expectLater(
      (collector()..planningEnded()).done,
      throwsA(isA<StateError>()),
    );
    final failed = collector()..planningEnded('no directory');
    await expectLater(failed.done, throwsA('no directory'));
    await expectLater(failed.updates, emitsDone);
  });

  test('planning that ends after a plan asks for no follow-up', () async {
    final subject = collector()
      ..planProduced(plan([_a]))
      ..planningEnded('too late to matter');
    expect(subject.resolve(_a, _notSent), isFalse);
    expect((await subject.done).single.msg, 'could not connect');
  });
}
