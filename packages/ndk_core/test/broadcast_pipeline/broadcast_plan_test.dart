import 'package:ndk_core/ndk_core.dart';
import 'package:test/test.dart';

void main() {
  const outbox = BroadcastTargetReason(
    BroadcastTargetRole.outbox,
    pubkey: 'alice',
  );
  const inbox = BroadcastTargetReason(BroadcastTargetRole.inbox, pubkey: 'bob');

  BroadcastPlan plan(
    List<BroadcastTarget> targets, {
    List<SkippedBroadcastTarget> skipped = const [],
    List<String> unresolved = const [],
  }) => BroadcastPlan(
    broadcastId: 'b1',
    planVersion: 'b1:v1',
    origin: BroadcastPlanOrigin.gossip,
    targets: targets,
    skipped: skipped,
    unresolvedRecipients: unresolved,
  );

  test('one relay in two spellings is one target with every reason', () {
    final result = plan([
      BroadcastTarget(relayUrl: 'wss://Relay.test/', reasons: [outbox]),
      BroadcastTarget(relayUrl: 'wss://relay.test:443', reasons: [inbox]),
    ]);

    expect(result.targets.keys, ['wss://relay.test']);
    final target = result.targets.values.single;
    expect(target.relayUrl, 'wss://relay.test');
    expect(target.reasons, {outbox, inbox});
    expect(result.skipped, isEmpty);
  });

  test('any number of trailing slashes is the same relay', () {
    final result = plan([
      for (final url in [
        'wss://r.test/a',
        'wss://r.test/a/',
        'wss://r.test/a//',
      ])
        BroadcastTarget(relayUrl: url, reasons: [inbox]),
    ]);
    expect(result.targets.keys, ['wss://r.test/a']);
  });

  test('invalid urls are skipped next to the ones the policy left out', () {
    const blocked = SkippedBroadcastTarget(
      'wss://blocked.test',
      BroadcastSkipReason.notPermitted,
    );
    final result = plan(
      [
        BroadcastTarget(relayUrl: 'https://web.test', reasons: [inbox]),
        BroadcastTarget(relayUrl: 'wss://ok.test', reasons: [inbox]),
      ],
      skipped: [blocked],
    );

    expect(result.targets.keys, ['wss://ok.test']);
    expect(result.skipped, [
      blocked,
      const SkippedBroadcastTarget(
        'https://web.test',
        BroadcastSkipReason.invalidUrl,
      ),
    ]);
  });

  test('a plan cannot be changed after it was made', () {
    final reasons = {outbox};
    final result = plan(
      [BroadcastTarget(relayUrl: 'wss://ok.test', reasons: reasons)],
      unresolved: ['bob'],
    );
    reasons.add(inbox);

    expect(result.targets.values.single.reasons, {outbox});
    expect(result.targets.clear, throwsUnsupportedError);
    expect(result.skipped.clear, throwsUnsupportedError);
    expect(result.unresolvedRecipients.clear, throwsUnsupportedError);
    expect(result.targets.values.single.reasons.clear, throwsUnsupportedError);
  });
}
