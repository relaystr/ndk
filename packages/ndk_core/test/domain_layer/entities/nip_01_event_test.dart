import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_utils.dart';
import 'package:test/test.dart';

Nip01Event _event(List<List<String>> tags) => Nip01Event(
  pubKey: 'pubkey',
  kind: 1,
  tags: tags,
  content: '',
  createdAt: 1,
);

String _sha256Id({required int createdAt}) => sha256
    .convert(utf8.encode(jsonEncode([0, 'pubkey', createdAt, 1, [], 'hello'])))
    .toString();

void main() {
  group('Nip01Event.createdAt', () {
    test('keeps 0 and hashes it into the id', () {
      final event = Nip01Event(
        pubKey: 'pubkey',
        kind: 1,
        tags: [],
        content: 'hello',
        createdAt: 0,
      );

      expect(event.createdAt, 0);
      expect(event.id, _sha256Id(createdAt: 0));
      expect(event.copyWith(content: 'other').createdAt, 0);
    });

    test('is the current time when omitted', () {
      final before = Nip01Event.secondsSinceEpoch();
      final event = Nip01Event(
        pubKey: 'pubkey',
        kind: 1,
        tags: [],
        content: 'hello',
      );
      final after = Nip01Event.secondsSinceEpoch();

      expect(event.createdAt, inInclusiveRange(before, after));
      expect(event.id, _sha256Id(createdAt: event.createdAt));
    });
  });

  group('Nip01Utils', () {
    test('calculates the id of an event at created_at 0', () async {
      expect(
        Nip01Utils.calculateEventIdSync(
          pubKey: 'pubkey',
          createdAt: 0,
          kind: 1,
          tags: [],
          content: 'hello',
        ),
        _sha256Id(createdAt: 0),
      );
      expect(
        await Nip01Utils.calculateEventId(
          publicKey: 'pubkey',
          createdAt: 0,
          kind: 1,
          tags: [],
          content: 'hello',
        ),
        _sha256Id(createdAt: 0),
      );
    });

    test('createEventCalculateId keeps created_at 0', () {
      final event = Nip01Utils.createEventCalculateId(
        pubKey: 'pubkey',
        kind: 1,
        tags: [],
        content: 'hello',
        createdAt: 0,
      );

      expect(event.createdAt, 0);
      expect(event.id, _sha256Id(createdAt: 0));
    });

    test('createEventCalculateId dates the event now by default', () {
      final before = Nip01Event.secondsSinceEpoch();
      final event = Nip01Utils.createEventCalculateId(
        pubKey: 'pubkey',
        kind: 1,
        tags: [],
        content: 'hello',
      );
      final after = Nip01Event.secondsSinceEpoch();

      expect(event.createdAt, inInclusiveRange(before, after));
      expect(event.id, _sha256Id(createdAt: event.createdAt));
    });
  });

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
