import 'dart:convert';

import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

void main() {
  group('Metadata', () {
    test('fromJson restores all Metadata fields', () {
      final json = {
        'pubKey': 'testPubKey',
        'content': {
          'name': 'John',
          'display_name': 'John Doe',
          'picture': 'http://example.com/picture.jpg',
          'banner': 'http://example.com/banner.jpg',
          'website': 'http://example.com',
          'about': 'About me',
          'nip05': 'john@example.com',
          'lud16': 'john@lightning.com',
          'lud06': 'lnurl1234',
          'custom_field': 'custom_value',
        },
        'tags': [
          ['i', 'github:alice', 'proof'],
        ],
        'refreshedTimestamp': 1234567890,
        'sources': ['relay1', 'relay2'],
        'updatedAt': 9876543210,
      };

      final metadata = Metadata.fromJson(json);

      expect(metadata.pubKey, 'testPubKey');
      expect(metadata.name, 'John');
      expect(metadata.displayName, 'John Doe');
      expect(metadata.picture, 'http://example.com/picture.jpg');
      expect(metadata.banner, 'http://example.com/banner.jpg');
      expect(metadata.website, 'http://example.com');
      expect(metadata.about, 'About me');
      expect(metadata.nip05, 'john@example.com');
      expect(metadata.lud16, 'john@lightning.com');
      expect(metadata.lud06, 'lnurl1234');
      expect(metadata.content['custom_field'], 'custom_value');
      expect(metadata.tags.length, 1);
      expect(metadata.tags[0], ['i', 'github:alice', 'proof']);
      expect(metadata.refreshedTimestamp, 1234567890);
      expect(metadata.sources, ['relay1', 'relay2']);
      expect(metadata.updatedAt, 9876543210);
    });

    test('toJson includes all Metadata fields', () {
      final metadata = Metadata(
        pubKey: 'testPubKey',
        name: 'John',
        displayName: 'John Doe',
        picture: 'http://example.com/picture.jpg',
        banner: 'http://example.com/banner.jpg',
        website: 'http://example.com',
        about: 'About me',
        nip05: 'john@example.com',
        lud16: 'john@lightning.com',
        lud06: 'lnurl1234',
        updatedAt: 1234567890,
        refreshedTimestamp: 9876543210,
        tags: [
          ['i', 'github:alice', 'proof'],
        ],
        content: {'custom_field': 'custom_value'},
      );
      metadata.sources = ['relay1', 'relay2'];

      final json = metadata.toJson();

      expect(json['pubKey'], 'testPubKey');
      expect(json['content']['name'], 'John');
      expect(json['content']['display_name'], 'John Doe');
      expect(json['content']['picture'], 'http://example.com/picture.jpg');
      expect(json['content']['banner'], 'http://example.com/banner.jpg');
      expect(json['content']['website'], 'http://example.com');
      expect(json['content']['about'], 'About me');
      expect(json['content']['nip05'], 'john@example.com');
      expect(json['content']['lud16'], 'john@lightning.com');
      expect(json['content']['lud06'], 'lnurl1234');
      expect(json['content']['custom_field'], 'custom_value');
      expect(json['tags'].length, 1);
      expect(json['tags'][0], ['i', 'github:alice', 'proof']);
      expect(json['refreshedTimestamp'], 9876543210);
      expect(json['sources'], ['relay1', 'relay2']);
      expect(json['updatedAt'], 1234567890);
    });

    test('roundtrip toJson fromJson preserves all data', () {
      final original = Metadata(
        pubKey: 'testPubKey',
        name: 'John',
        displayName: 'John Doe',
        updatedAt: 1234567890,
        refreshedTimestamp: 9876543210,
        tags: [
          ['i', 'github:alice', 'proof'],
        ],
        content: {'custom_field': 'custom_value'},
      );
      original.sources = ['relay1', 'relay2'];

      final json = original.toJson();
      final restored = Metadata.fromJson(json);

      expect(restored.pubKey, original.pubKey);
      expect(restored.name, original.name);
      expect(restored.displayName, original.displayName);
      expect(restored.content['custom_field'], 'custom_value');
      expect(restored.tags.length, 1);
      expect(restored.tags[0], ['i', 'github:alice', 'proof']);
      expect(restored.refreshedTimestamp, original.refreshedTimestamp);
      expect(restored.sources, original.sources);
      expect(restored.updatedAt, original.updatedAt);
    });

    test('fromEvent', () {
      final event = Nip01Event(
        pubKey: 'testPubKey',
        content: '{"name":"John","display_name":"John Doe"}',
        kind: Metadata.kKind,
        tags: [],
        createdAt: 1234567890,
      );

      final metadata = Metadata.fromEvent(event);

      expect(metadata.pubKey, 'testPubKey');
      expect(metadata.name, 'John');
      expect(metadata.displayName, 'John Doe');
      expect(metadata.updatedAt, 1234567890);
    });

    test('toEvent', () {
      final metadata = Metadata(
        pubKey: 'testPubKey',
        name: 'John',
        displayName: 'John Doe',
        updatedAt: 1234567890,
      );

      final event = metadata.toEvent();

      expect(event.pubKey, 'testPubKey');
      expect(event.kind, Metadata.kKind);
      expect(event.createdAt, 1234567890);

      final content = jsonDecode(event.content);
      expect(content['name'], 'John');
      expect(content['display_name'], 'John Doe');
    });

    test('toEvent keeps updatedAt 0', () {
      final metadata = Metadata(pubKey: 'testPubKey', updatedAt: 0);

      expect(metadata.toEvent().createdAt, 0);
    });

    test('toEvent dates the event now without updatedAt', () {
      final before = Nip01Event.secondsSinceEpoch();
      final event = Metadata(pubKey: 'testPubKey').toEvent();
      final after = Nip01Event.secondsSinceEpoch();

      expect(event.createdAt, inInclusiveRange(before, after));
    });

    test('cleanNip05', () {
      expect(Metadata(nip05: '_@example.com').cleanNip05, '@example.com');
      expect(
        Metadata(nip05: 'John@EXAMPLE.COM').cleanNip05,
        'john@example.com',
      );
      expect(Metadata(nip05: null).cleanNip05, null);
    });

    test('getName', () {
      expect(
        Metadata(
          displayName: 'John Doe',
          name: 'John',
          pubKey: 'testPubKey',
        ).getName(),
        'John Doe',
      );
      expect(Metadata(name: 'John', pubKey: 'testPubKey').getName(), 'John');
      expect(Metadata(pubKey: 'testPubKey').getName(), 'testPubKey');
    });

    test('matchesSearch', () {
      final metadata = Metadata(displayName: 'John Doe', name: 'JohnnyD');

      expect(metadata.matchesSearch('John'), true);
      expect(metadata.matchesSearch('Doe'), true);
      expect(metadata.matchesSearch('Johnny'), true);
      expect(metadata.matchesSearch('Alice'), false);
    });

    test('equality', () {
      final metadata1 = Metadata(pubKey: 'testPubKey1');
      final metadata2 = Metadata(pubKey: 'testPubKey1');
      final metadata3 = Metadata(pubKey: 'testPubKey2');

      expect(metadata1 == metadata2, true);
      expect(metadata1 == metadata3, false);
    });

    test('two versions of a profile are not equal', () {
      final cached = Metadata(pubKey: 'a', name: 'Old', updatedAt: 1);

      expect(cached, isNot(Metadata(pubKey: 'a', name: 'Old', updatedAt: 2)));
      expect(cached, isNot(Metadata(pubKey: 'a', name: 'New', updatedAt: 1)));
      expect(
        cached,
        isNot(
          Metadata(
            pubKey: 'a',
            name: 'Old',
            updatedAt: 1,
            tags: [
              ['i', 'github:alice', 'proof'],
            ],
          ),
        ),
      );
    });

    test('distinct keeps the update of a profile', () async {
      final cached = Metadata(pubKey: 'a', name: 'Old', updatedAt: 1);
      final fresh = Metadata(pubKey: 'a', name: 'New', updatedAt: 2);

      final names = await Stream.fromIterable([cached, fresh])
          .distinct()
          .map((metadata) => metadata.name)
          .toList();

      expect(names, ['Old', 'New']);
    });

    test('the same event parsed twice gives equal metadata', () {
      final event = Nip01Event(
        pubKey: 'a',
        kind: Metadata.kKind,
        tags: [
          ['i', 'github:alice', 'proof'],
        ],
        content: jsonEncode({
          'name': 'John',
          'fields': [
            {'name': 'Website', 'value': 'https://example.com'},
          ],
        }),
        createdAt: 1,
      );

      final first = Metadata.fromEvent(event);
      final second = Metadata.fromEvent(event);

      expect(first, second);
      expect(first.hashCode, second.hashCode);
    });

    test('a change inside a nested custom field breaks equality', () {
      Metadata withField(Object? value) => Metadata(
        pubKey: 'a',
        updatedAt: 1,
        content: {
          'fields': [
            {'value': value},
          ],
        },
      );

      expect(withField('x'), withField('x'));
      expect(withField('x'), isNot(withField('y')));
      expect(withField('x'), isNot(withField(['x'])));
    });

    test('a null field is not equal to a missing one', () {
      final withNull = Metadata(pubKey: 'a', content: {'custom': null});
      final withOther = Metadata(pubKey: 'a', content: {'other': null});

      expect(withNull, isNot(withOther));
      expect(withNull, isNot(Metadata(pubKey: 'a')));
    });

    test('equality ignores where and when the profile was fetched', () {
      final first = Metadata(pubKey: 'a', name: 'John', refreshedTimestamp: 1)
        ..sources = ['wss://relay1.example.com'];
      final second = Metadata(pubKey: 'a', name: 'John', refreshedTimestamp: 2)
        ..sources = ['wss://relay2.example.com'];

      expect(first, second);
    });

    test('comparing deeply nested content does not overflow the stack', () {
      const depth = 100000;
      final content = '{"a":${'[' * depth}${']' * depth}}';
      Metadata parse() =>
          Metadata(pubKey: 'a', content: jsonDecode(content), updatedAt: 1);

      expect(parse() == parse(), isTrue);
    });

    test('hashCode', () {
      final metadata = Metadata(pubKey: 'testPubKey');
      expect(metadata.hashCode, 'testPubKey'.hashCode);
    });

    group('malformed content', () {
      final fields = <String, String? Function(Metadata)>{
        'name': (m) => m.name,
        'display_name': (m) => m.displayName,
        'picture': (m) => m.picture,
        'banner': (m) => m.banner,
        'website': (m) => m.website,
        'about': (m) => m.about,
        'nip05': (m) => m.nip05,
        'lud16': (m) => m.lud16,
        'lud06': (m) => m.lud06,
      };
      final parsers = <String, Metadata Function(String)>{
        'fromEvent': (content) => Metadata.fromEvent(
          Nip01Event(
            pubKey: 'a',
            kind: Metadata.kKind,
            tags: [],
            content: content,
            createdAt: 1,
          ),
        ),
        'fromJson': (content) => Metadata.fromJson({
          'pubKey': 'a',
          'content': jsonDecode(content),
          'updatedAt': 1,
        }),
      };

      for (final MapEntry(key: parser, value: parse) in parsers.entries) {
        for (final field in fields.keys) {
          test('$parser drops only $field when it is not a string', () {
            for (final value in [
              42,
              true,
              ['x'],
              {'x': 'y'},
            ]) {
              final content = {
                for (final key in fields.keys) key: 'valid $key',
                field: value,
              };

              final metadata = parse(jsonEncode(content));

              for (final MapEntry(:key, value: read) in fields.entries) {
                expect(read(metadata), key == field ? isNull : 'valid $key');
              }
              expect(metadata.content, content);
            }
          });
        }

        test('$parser reads content that is not an object as empty', () {
          for (final content in ['[]', '[{"name":"x"}]', '42', '"x"', 'null']) {
            final metadata = parse(content);

            expect(metadata.pubKey, 'a');
            expect(metadata.updatedAt, 1);
            expect(metadata.name, isNull);
            expect(metadata.content, isEmpty);
          }
        });
      }

      test('fromEvent reads content that is not JSON as empty', () {
        for (final content in ['', ' ', 'hello', '{"name":"x"', '{name:x}']) {
          final metadata = parsers['fromEvent']!(content);

          expect(metadata.pubKey, 'a');
          expect(metadata.content, isEmpty);
        }
      });

      test('a malformed profile can be edited', () {
        final metadata = parsers['fromEvent']!('[]')..name = 'John';

        expect(jsonDecode(metadata.toEvent().content), {'name': 'John'});
      });
    });

    test('fromEvent preserves tags', () {
      final event = Nip01Event(
        pubKey: 'testPubKey',
        content: '{"name":"John"}',
        kind: Metadata.kKind,
        tags: [
          ['i', 'github:alice', 'proof'],
          ['i', 'twitter:bob', 'proof2'],
        ],
        createdAt: 1234567890,
      );

      final metadata = Metadata.fromEvent(event);

      expect(metadata.tags.length, 2);
      expect(metadata.tags[0], ['i', 'github:alice', 'proof']);
      expect(metadata.tags[1], ['i', 'twitter:bob', 'proof2']);
    });

    test('toEvent includes tags', () {
      final metadata = Metadata(
        pubKey: 'testPubKey',
        name: 'John',
        updatedAt: 1234567890,
        tags: [
          ['i', 'github:alice', 'proof'],
        ],
      );

      final event = metadata.toEvent();

      expect(event.tags.length, 1);
      expect(event.tags[0], ['i', 'github:alice', 'proof']);
    });

    test('roundtrip fromEvent toEvent preserves tags', () {
      final originalEvent = Nip01Event(
        pubKey: 'testPubKey',
        content: '{"name":"John","display_name":"John Doe"}',
        kind: Metadata.kKind,
        tags: [
          ['i', 'github:alice', 'proof'],
          ['i', 'twitter:bob', 'proof2'],
        ],
        createdAt: 1234567890,
      );

      final metadata = Metadata.fromEvent(originalEvent);
      final recreatedEvent = metadata.toEvent();

      expect(recreatedEvent.tags.length, 2);
      expect(recreatedEvent.tags[0], ['i', 'github:alice', 'proof']);
      expect(recreatedEvent.tags[1], ['i', 'twitter:bob', 'proof2']);
    });

    test('copyWith copies tags', () {
      final metadata = Metadata(
        pubKey: 'testPubKey',
        tags: [
          ['i', 'github:alice', 'proof'],
        ],
      );

      final copied = metadata.copyWith();

      expect(copied.tags.length, 1);
      expect(copied.tags[0], ['i', 'github:alice', 'proof']);
    });

    test('copyWith updates tags', () {
      final metadata = Metadata(
        pubKey: 'testPubKey',
        tags: [
          ['i', 'github:alice', 'proof'],
        ],
      );

      final copied = metadata.copyWith(
        tags: [
          ['i', 'twitter:bob', 'proof2'],
        ],
      );

      expect(copied.tags.length, 1);
      expect(copied.tags[0], ['i', 'twitter:bob', 'proof2']);
    });

    test('fromEvent preserves content', () {
      final event = Nip01Event(
        pubKey: 'testPubKey',
        content: '{"name":"John","custom_field":"custom_value"}',
        kind: Metadata.kKind,
        tags: [],
        createdAt: 1234567890,
      );

      final metadata = Metadata.fromEvent(event);

      expect(metadata.content, isNotNull);
      expect(metadata.content['custom_field'], 'custom_value');
      expect(metadata.content['name'], 'John');
    });

    test('toEvent preserves custom fields from content', () {
      final metadata = Metadata(
        pubKey: 'testPubKey',
        name: 'John',
        updatedAt: 1234567890,
        content: {
          'name': 'OldName',
          'custom_field': 'custom_value',
          'another_custom': 123,
        },
      );

      final event = metadata.toEvent();
      final content = jsonDecode(event.content);

      // Known fields should be updated
      expect(content['name'], 'John');
      // Custom fields should be preserved
      expect(content['custom_field'], 'custom_value');
      expect(content['another_custom'], 123);
    });

    test('roundtrip preserves custom fields and tags', () {
      final originalEvent = Nip01Event(
        pubKey: 'testPubKey',
        content: '{"name":"John","display_name":"John Doe","custom":"value"}',
        kind: Metadata.kKind,
        tags: [
          ['i', 'github:alice', 'proof'],
        ],
        createdAt: 1234567890,
      );

      final metadata = Metadata.fromEvent(originalEvent);
      final recreatedEvent = metadata.toEvent();
      final content = jsonDecode(recreatedEvent.content);

      // Known fields preserved
      expect(content['name'], 'John');
      expect(content['display_name'], 'John Doe');
      // Custom fields preserved
      expect(content['custom'], 'value');
      // Tags preserved
      expect(recreatedEvent.tags.length, 1);
      expect(recreatedEvent.tags[0], ['i', 'github:alice', 'proof']);
    });

    test('modifying known fields keeps custom fields intact', () {
      final metadata = Metadata.fromEvent(
        Nip01Event(
          pubKey: 'testPubKey',
          content:
              '{"name":"John","custom_field":"custom_value","another":456}',
          kind: Metadata.kKind,
          tags: [],
          createdAt: 1234567890,
        ),
      );

      // Modify a known field
      metadata.name = 'Jane';
      metadata.updatedAt = 9999999999;

      final event = metadata.toEvent();
      final content = jsonDecode(event.content);

      // Modified field updated
      expect(content['name'], 'Jane');
      // Custom fields still there
      expect(content['custom_field'], 'custom_value');
      expect(content['another'], 456);
    });

    test('copyWith copies content', () {
      final metadata = Metadata(
        pubKey: 'testPubKey',
        content: {'custom': 'value'},
      );

      final copied = metadata.copyWith();

      expect(copied.content, isNotNull);
      expect(copied.content['custom'], 'value');
    });

    test('copyWith leaves the original untouched', () {
      final original = Metadata(pubKey: 'a', name: 'Old', updatedAt: 1);
      final content = <String, dynamic>{'custom': 'value'};

      final edited = original.copyWith(name: 'New');
      original.copyWith(name: 'New', content: content);

      expect(original.content, {'name': 'Old'});
      expect(content, {'custom': 'value'});
      expect(edited, isNot(original));
    });

    test('copyWith updates content', () {
      final metadata = Metadata(
        pubKey: 'testPubKey',
        content: {'custom': 'old'},
      );

      final copied = metadata.copyWith(
        content: {'custom': 'new', 'added': 'field'},
      );

      expect(copied.content['custom'], 'new');
      expect(copied.content['added'], 'field');
    });

    test('empty content does not break toEvent', () {
      final metadata = Metadata(
        pubKey: 'testPubKey',
        name: 'John',
        updatedAt: 1234567890,
      );

      final event = metadata.toEvent();
      final content = jsonDecode(event.content);

      expect(content['name'], 'John');
      expect(content.containsKey('custom'), false);
    });

    test('should be able to add a tag when the list is empty', () {
      final metadata = Metadata();
      metadata.tags.add([]);
      expect(metadata.tags, isNotEmpty);
    });

    test('setCustomField creates content and sets value', () {
      final metadata = Metadata(pubKey: 'testPubKey');

      metadata.setCustomField('badges', ['A', 'B']);

      expect(metadata.content, isNotNull);
      expect(metadata.getCustomField('badges'), ['A', 'B']);
    });

    test('setCustomField updates existing content', () {
      final metadata = Metadata(
        pubKey: 'testPubKey',
        content: {'existing': 'value'},
      );

      metadata.setCustomField('new_field', 'new_value');

      expect(metadata.getCustomField('existing'), 'value');
      expect(metadata.getCustomField('new_field'), 'new_value');
    });

    test('getCustomField returns null for non-existent key', () {
      final metadata = Metadata(pubKey: 'testPubKey');

      expect(metadata.getCustomField('nonexistent'), null);
    });

    test('getCustomField returns value for existing key', () {
      final metadata = Metadata(
        pubKey: 'testPubKey',
        content: {'custom': 'value'},
      );

      expect(metadata.getCustomField('custom'), 'value');
    });

    test('setCustomField is reflected in toEvent output', () {
      final metadata = Metadata(
        pubKey: 'testPubKey',
        name: 'John',
        updatedAt: 1234567890,
      );

      metadata.setCustomField('badges', ['A', 'B']);

      final event = metadata.toEvent();
      final content = jsonDecode(event.content);

      expect(content['name'], 'John');
      expect(content['badges'], ['A', 'B']);
    });

    test('set custom field update known field', () {
      final metadata = Metadata(name: 'John');
      metadata.setCustomField('name', "Alice");

      expect(metadata.name, equals("Alice"));
    });

    test('helper setter update content', () {
      final metadata = Metadata(name: 'John');
      metadata.name = "Alice";

      expect(metadata.content["name"], equals("Alice"));
      expect(metadata.getCustomField("name"), equals("Alice"));
    });
  });

  test("complete metadata workflow preserves all data", () async {
    final keypair = Bip340.generatePrivateKey();

    final signer = Bip340EventSigner(
      privateKey: keypair.privateKey,
      publicKey: keypair.publicKey,
    );

    final cache = MemCacheManager();

    final metadataEvent = Nip01Event(
      pubKey: keypair.publicKey,
      kind: 0,
      tags: [
        ["i", "badge"],
      ],
      content: '{"name":"Alice","badges":["A","B"]}',
    );

    final signedMetadataEvent = await signer.sign(metadataEvent);

    await cache.saveEvent(signedMetadataEvent);

    final savedMetadata = await cache.loadMetadata(keypair.publicKey);

    expect(savedMetadata, isNotNull);

    savedMetadata!.tags.add(["i", "test"]);

    final newMetadataEvent = savedMetadata.toEvent();

    final newMetadataSignedEvent = await signer.sign(newMetadataEvent);

    expect(newMetadataSignedEvent.tags.length, equals(2));
    expect(
      List.from(jsonDecode(newMetadataSignedEvent.content)["badges"]).length,
      equals(2),
    );
  });
}
