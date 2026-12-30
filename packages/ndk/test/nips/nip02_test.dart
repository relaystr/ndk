import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk/domain_layer/entities/contact_list.dart';
import 'package:ndk_core/domain_layer/entities/read_write_marker.dart';

import 'package:test/test.dart';

void main() {
  group('Nip02', () {
    test('fromEvent', () {
      final event = Nip01Event(
        createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        pubKey: 'pubkeyUser1',
        kind: ContactList.kKind,
        content: "{\"wss://nos.lol\":{\"read\":true,\"write\":true},\"wss://relay.damus.io\":{\"read\":true,\"write\":true}}",
        tags: [
          ['p', 'contact1'],
          ['p', 'contact2'],
          ['p', 'contact3'],
          ['p', 'contact4', 'wss://relay.com', 'petname'],
          ['invalid'],
        ],
      );
      final nip02 = ContactList.fromEvent(event);
      expect(nip02.contacts, ['contact1', 'contact2', 'contact3', 'contact4']);
      expect(ContactList.relaysFromContent(event), {
        "wss://nos.lol": ReadWriteMarker.readWrite,
        "wss://relay.damus.io": ReadWriteMarker.readWrite,
      });
    });

    test('toEvent', () {
      final nip02 = ContactList(
        pubKey: 'pubkey123',
        contacts: ['contact1', 'contact2', 'contact3'],
      );
      final myEvent = nip02.toEvent();
      expect(myEvent.pubKey, equals('pubkey123'));
      expect(myEvent.kind, equals(ContactList.kKind));
      expect(
        myEvent.tags,
        equals([
          ['p', 'contact1', '', ''],
          ['p', 'contact2', '', ''],
          ['p', 'contact3', '', ''],
        ]),
      );
      expect(myEvent.content, equals(''));
      expect(myEvent.createdAt, equals(nip02.createdAt));
    });

    group('equality', () {
      ContactList build({
        String pubKey = 'a',
        int createdAt = 1,
        List<String> contacts = const ['b', 'c'],
        List<String> contactRelays = const ['wss://b.example.com', ''],
        List<String> petnames = const ['bob', ''],
        List<String> followedTags = const ['nostr'],
        List<String> followedCommunities = const ['34550:a:community'],
        List<String> followedEvents = const ['event1'],
      }) => ContactList(pubKey: pubKey, contacts: [...contacts])
        ..createdAt = createdAt
        ..contactRelays = [...contactRelays]
        ..petnames = [...petnames]
        ..followedTags = [...followedTags]
        ..followedCommunities = [...followedCommunities]
        ..followedEvents = [...followedEvents];

      test('the same event parsed twice gives equal lists', () {
        final event = build().toEvent();

        final first = ContactList.fromEvent(event);
        final second = ContactList.fromEvent(event);

        expect(first, second);
        expect(first.hashCode, second.hashCode);
      });

      test('a change in any published field breaks equality', () {
        final changed = {
          'pubKey': build(pubKey: 'z'),
          'createdAt': build(createdAt: 2),
          'added contact': build(contacts: ['b', 'c', 'd']),
          'removed contact': build(contacts: ['b']),
          'contact order': build(contacts: ['c', 'b']),
          'contactRelays': build(contactRelays: ['wss://z.example.com', '']),
          'petnames': build(petnames: ['bobby', '']),
          'followedTags': build(followedTags: ['bitcoin']),
          'followedCommunities': build(followedCommunities: []),
          'followedEvents': build(followedEvents: ['event1', 'event2']),
        };

        for (final MapEntry(:key, :value) in changed.entries) {
          expect(build() == value, isFalse, reason: key);
          expect(value == build(), isFalse, reason: key);
        }
      });

      test('a missing relay or petname is equal to an empty one', () {
        final edited = build();
        edited.contacts.add('d');

        final reloaded = ContactList.fromEvent(edited.toEvent());

        expect(reloaded.petnames, ['bob', '', '']);
        expect(edited, reloaded);
        expect(reloaded, edited);
      });

      test('ignores where and when the list was fetched', () {
        final first = build()
          ..loadedTimestamp = 1
          ..sources = ['wss://relay1.example.com'];
        final second = build()
          ..loadedTimestamp = 2
          ..sources = ['wss://relay2.example.com'];

        expect(first, second);
      });

      test('distinct skips a reload and keeps an update', () async {
        final event = build().toEvent();
        final update = build(createdAt: 2, contacts: ['b', 'c', 'd']);

        final contacts = await Stream.fromIterable([
          ContactList.fromEvent(event),
          ContactList.fromEvent(event),
          update,
        ]).distinct().map((list) => list.contacts).toList();

        expect(contacts, [
          ['b', 'c'],
          ['b', 'c', 'd'],
        ]);
      });
    });
  });
}
