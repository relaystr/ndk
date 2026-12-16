import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:test/test.dart';

Nip01Event _event(List<List<String>> tags) => Nip01Event(
  pubKey: 'pubkey',
  kind: 1,
  tags: tags,
  content: '',
  createdAt: 1,
);

void main() {
  group('Nip01Event.getTags', () {
    test('returns the tag values byte for byte', () {
      final event = _event([
        ['d', ' Article-A '],
        ['d', 'article-a'],
      ]);

      expect(event.getTags('d'), [' Article-A ', 'article-a']);
    });

    test('is case-sensitive on the tag name', () {
      final event = _event([
        ['A', 'root'],
        ['a', 'parent'],
      ]);

      expect(event.getTags('A'), ['root']);
      expect(event.getTags('a'), ['parent']);
    });

    test('skips tags without a value', () {
      final event = _event([
        ['e'],
        ['e', 'id'],
      ]);

      expect(event.getTags('e'), ['id']);
    });
  });

  group('Nip01Event.tTags', () {
    test('lowercases and trims hashtags (NIP-24)', () {
      final event = _event([
        ['t', ' Nostr '],
        ['t', 'bitcoin'],
      ]);

      expect(event.tTags, ['nostr', 'bitcoin']);
    });
  });

  group('Nip01Event.pTags', () {
    test('returns pubkeys as the event carries them', () {
      final event = _event([
        ['p', 'pubkey'],
      ]);

      expect(event.pTags, ['pubkey']);
    });
  });

  group('Nip01Event.replyETags', () {
    test('returns reply event ids as the event carries them', () {
      final event = _event([
        ['e', 'EventId', '', 'reply'],
      ]);

      expect(event.replyETags, ['EventId']);
    });
  });
}
