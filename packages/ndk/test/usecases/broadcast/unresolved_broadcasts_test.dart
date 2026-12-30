import 'package:ndk/domain_layer/usecases/broadcast/unresolved_broadcasts.dart';
import 'package:ndk/entities.dart';
import 'package:test/test.dart';

void main() {
  UnresolvedBroadcast broadcast(String content) => UnresolvedBroadcast(
    event: Nip01Event(
      pubKey: 'a' * 64,
      kind: 1,
      tags: const [],
      content: content,
    ),
    recipients: {'b' * 64},
  );

  late DateTime now;
  late UnresolvedBroadcasts unresolved;

  setUp(() {
    now = DateTime(2025);
    unresolved = UnresolvedBroadcasts(now: () => now);
  });

  test('waits longer before each look, then gives up', () {
    final entry = broadcast('note');
    unresolved.add(entry);
    for (final (looks, delay) in UnresolvedBroadcasts.delays.indexed) {
      now = now.add(delay - const Duration(seconds: 1));
      expect(unresolved.takeDue(), isEmpty);
      now = now.add(const Duration(seconds: 1));
      expect(unresolved.takeDue(), [(entry, looks)]);
      expect(unresolved.takeDue(), isEmpty);
      unresolved.add(entry, looks: looks + 1);
    }
    now = now.add(const Duration(days: 1));
    expect(unresolved.takeDue(), isEmpty);
  });

  test('keeps nothing without recipients, nor too much', () {
    unresolved.add(broadcast('done').withRecipients({}));
    for (var n = 0; n <= 1000; n++) {
      unresolved.add(broadcast('note $n'));
    }
    now = now.add(const Duration(hours: 1));
    final due = unresolved.takeDue();
    expect(due, hasLength(1000));
    expect(due.first.$1.event.content, 'note 1');

    unresolved
      ..add(broadcast('note'))
      ..clear();
    now = now.add(const Duration(hours: 1));
    expect(unresolved.takeDue(), isEmpty);
  });
}
