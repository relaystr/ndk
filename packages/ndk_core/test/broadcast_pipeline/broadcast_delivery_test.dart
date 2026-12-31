import 'package:ndk_core/ndk_core.dart';
import 'package:test/test.dart';

const _a = 'wss://a.test';
const _b = 'wss://b.test';
const _c = 'wss://c.test';
const _hint = 'wss://hint.test';
const _accepted = RelayPublishOutcome(RelayPublishStatus.accepted);
const _rejected = RelayPublishOutcome(RelayPublishStatus.rejected);

BroadcastTargetReason _reason(BroadcastTargetRole role, [String? pubkey]) =>
    BroadcastTargetReason(role, pubkey: pubkey);

BroadcastPlan _plan(
  Map<String, List<BroadcastTargetReason>> targets, {
  List<SkippedBroadcastTarget> skipped = const [],
  Set<String> unresolved = const {},
  Set<String> leftOut = const {},
  Set<String> references = const {},
}) => BroadcastPlan(
  broadcastId: 'b1',
  planVersion: targets.keys.join(),
  origin: BroadcastPlanOrigin.gossip,
  targets: [
    for (final MapEntry(key: url, value: reasons) in targets.entries)
      BroadcastTarget(relayUrl: url, reasons: reasons),
  ],
  skipped: skipped,
  unresolvedRecipients: unresolved,
  leftOutRecipients: leftOut,
  unresolvedReferences: references,
);

BroadcastCoverage _coverage(int targets, int accepted, int pending) =>
    BroadcastCoverage(targets: targets, accepted: accepted, pending: pending);

void main() {
  final toEverybody = _plan(
    {
      _a: [
        _reason(BroadcastTargetRole.outbox, 'alice'),
        _reason(BroadcastTargetRole.inbox, 'bob'),
      ],
      _b: [
        _reason(BroadcastTargetRole.inbox, 'bob'),
        _reason(BroadcastTargetRole.inbox, 'carol'),
      ],
      _hint: [_reason(BroadcastTargetRole.inferredInbox, 'dave')],
    },
    skipped: const [SkippedBroadcastTarget(_c, BroadcastSkipReason.overLimit)],
    unresolved: {'dave'},
    leftOut: {'erin'},
    references: {'e1'},
  );

  test('one relay counts for everyone it serves', () async {
    final collector = BroadcastCollector(considerDonePercent: 1)
      ..planProduced(toEverybody)
      ..resolve(_a, _accepted)
      ..resolve(_hint, _accepted);
    final open = await collector.deliveryUpdates.first;
    expect(open.isFinal, isFalse);
    expect(open.publication, _coverage(1, 1, 0));
    expect(open.recipients, {
      'bob': _coverage(2, 1, 1),
      'carol': _coverage(1, 0, 1),
      'dave': _coverage(0, 0, 0),
      'erin': _coverage(0, 0, 0),
    });
    expect(open.skipped.single.relayUrl, _c);
    expect(open.unresolvedReferences, {'e1'});

    collector
      ..resolve(_b, _rejected)
      ..planNotProduced()
      ..end();
    final delivery = await collector.deliveryDone;
    expect(delivery?.isFinal, isTrue);
    expect(delivery?.recipients['bob']?.isReached, isTrue);
    expect(delivery?.recipients['carol'], _coverage(1, 0, 0));
    expect(delivery?.targets[1].outcome, _rejected);
  });

  test('goes on after enough relays answered', () async {
    final collector = BroadcastCollector(considerDonePercent: 0.3)
      ..planProduced(toEverybody)
      ..resolve(_a, _accepted);
    expect(collector.isDone, isTrue);
    expect(
      (await collector.done).where((r) => r.broadcastSuccessful).length,
      1,
    );

    collector
      ..resolve(_b, _accepted)
      ..end();
    final delivery = await collector.deliveryDone;
    expect(delivery?.recipients['carol']?.isReached, isTrue);
    expect(delivery?.targets.last.outcome?.status, RelayPublishStatus.timedOut);
  });

  test('a skipped relay that is used later is no longer skipped', () async {
    final collector = BroadcastCollector(considerDonePercent: 1)
      ..planProduced(toEverybody)
      ..resolve(_b, _rejected)
      ..planProduced(
        _plan({
          _c: [_reason(BroadcastTargetRole.inbox, 'carol')],
        }),
      );
    final delivery = await collector.deliveryUpdates.first;
    expect(delivery.skipped, isEmpty);
    expect(delivery.recipients['carol'], _coverage(2, 0, 1));
  });

  test('relays the caller did not permit are reported', () async {
    final collector = BroadcastCollector(
      considerDonePercent: 1,
      explicitRelays: [_a],
    )..planProduced(toEverybody);
    final delivery = await collector.deliveryUpdates.first;
    expect(delivery.targets.single.target.relayUrl, _a);
    expect(
      delivery.skipped,
      contains(
        const SkippedBroadcastTarget(_b, BroadcastSkipReason.notPermitted),
      ),
    );
  });

  test('a broadcast that fails has no delivery', () async {
    final collector = BroadcastCollector(considerDonePercent: 1)
      ..fail(StateError('no signer'))
      ..end();
    expect(await collector.deliveryUpdates.isEmpty, isTrue);
    expect(await collector.deliveryDone, isNull);
  });

  test('without the pipeline there is none either', () async {
    final response = NdkBroadcastResponse(
      publishEvent: Nip01Event(
        pubKey: 'a' * 64,
        kind: 1,
        tags: const [],
        content: '',
      ),
      broadcastDoneStream: Stream.value(const []),
    );
    expect(await response.deliveryUpdates.isEmpty, isTrue);
    expect(await response.deliveryDone, isNull);
  });
}
