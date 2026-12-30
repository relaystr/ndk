import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk/shared/nips/nip25/reactions.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../helpers/test_ndk.dart';
import '../mocks/mock_event_verifier.dart';
import '../mocks/mock_relay.dart';

void main() {
  final alice = Bip340.generatePrivateKey();
  final bob = Bip340.generatePrivateKey();
  final carol = Bip340.generatePrivateKey();

  Nip01Event targetEvent({
    int kind = Nip01Event.kTextNodeKind,
    List<List<String>> tags = const [],
  }) => Nip01Event(
    pubKey: bob.publicKey,
    kind: kind,
    tags: tags,
    content: "target",
  );

  group('Reaction.tagsFor', () {
    test('tags id, author and kind with the relay hint', () {
      final target = targetEvent();

      expect(Reaction.tagsFor(target, relayHint: "wss://relay.example.com/"), [
        ["e", target.id, "wss://relay.example.com", bob.publicKey],
        ["p", bob.publicKey, "wss://relay.example.com"],
        ["k", "1"],
      ]);
    });

    for (final hint in [
      null,
      "",
      "not a relay",
      "wss://relay.example.com/v1?token=SECRET",
    ]) {
      test('keeps the author position without a usable hint: $hint', () {
        final target = targetEvent();

        expect(Reaction.tagsFor(target, relayHint: hint), [
          ["e", target.id, "", bob.publicKey],
          ["p", bob.publicKey],
          ["k", "1"],
        ]);
      });
    }

    test('adds the coordinate of an addressable event', () {
      final target = targetEvent(
        kind: 30023,
        tags: [
          ["d", "my:article"],
        ],
      );

      expect(Reaction.tagsFor(target, relayHint: "wss://relay.example.com"), [
        ["e", target.id, "wss://relay.example.com", bob.publicKey],
        [
          "a",
          "30023:${bob.publicKey}:my:article",
          "wss://relay.example.com",
          bob.publicKey,
        ],
        ["p", bob.publicKey, "wss://relay.example.com"],
        ["k", "30023"],
      ]);
    });

    test('tolerates an addressable event without a d tag', () {
      expect(
        Reaction.tagsFor(targetEvent(kind: 30023)),
        contains(equals(["a", "30023:${bob.publicKey}:", "", bob.publicKey])),
      );
    });

    test(
      'copies a d tag up to the limit and drops the coordinate above it',
      () {
        List<String> tagNames(int dTagLength) => Reaction.tagsFor(
          targetEvent(
            kind: 30023,
            tags: [
              ["d", "x" * dTagLength],
            ],
          ),
        ).map((tag) => tag.first).toList();

        expect(tagNames(Reaction.kMaxDTagLength), ["e", "a", "p", "k"]);
        expect(tagNames(Reaction.kMaxDTagLength + 1), ["e", "p", "k"]);
      },
    );

    test('does not inherit the thread participants of the target', () {
      final target = targetEvent(
        tags: [
          ["e", "root-id", "", "root"],
          ["p", carol.publicKey],
        ],
      );
      final tags = Reaction.tagsFor(target);

      expect(tags.where((tag) => tag.first == "e").map((tag) => tag[1]), [
        target.id,
      ]);
      expect(tags.where((tag) => tag.first == "p").map((tag) => tag[1]), [
        bob.publicKey,
      ]);
    });
  });

  for (final engine in NdkEngine.values) {
    group('broadcastReaction $engine', () {
      late MockRelay aliceOutbox;
      late MockRelay bobInbox;
      late MockRelay carolInbox;
      late Ndk ndk;

      setUp(() async {
        aliceOutbox = MockRelay(name: "alice outbox");
        bobInbox = MockRelay(name: "bob inbox");
        carolInbox = MockRelay(name: "carol inbox");
        await Future.wait([
          aliceOutbox.startServer(),
          bobInbox.startServer(),
          carolInbox.startServer(),
        ]);

        final cache = MemCacheManager();
        final relayLists = {
          alice.publicKey: {aliceOutbox.url: ReadWriteMarker.writeOnly},
          bob.publicKey: {bobInbox.url: ReadWriteMarker.readOnly},
          carol.publicKey: {carolInbox.url: ReadWriteMarker.readOnly},
        };
        for (final entry in relayLists.entries) {
          await cache.saveUserRelayList(
            UserRelayList.fromNip65(
              Nip65(
                pubKey: entry.key,
                relays: entry.value,
                createdAt: Nip01Event.secondsSinceEpoch(),
              ),
            ),
          );
        }

        ndk = createTestNdk(
          NdkConfig(
            eventVerifier: MockEventVerifier(),
            cache: cache,
            engine: engine,
            bootstrapRelays: [aliceOutbox.url],
            ignoreRelays: [],
          ),
        );
        ndk.accounts.loginPrivateKey(
          pubkey: alice.publicKey,
          privkey: alice.privateKey!,
        );
        await ndk.relays.seedRelaysConnected;
      });

      tearDown(() async {
        await ndk.destroy();
        await Future.wait([
          aliceOutbox.stopServer(),
          bobInbox.stopServer(),
          carolInbox.stopServer(),
        ]);
      });

      Iterable<Nip01Event> reactionsAt(MockRelay relay) =>
          relay.receivedEvents.where((event) => event.kind == Reaction.kKind);

      Future<void> waitForReaction(MockRelay relay) async {
        final deadline = DateTime.now().add(const Duration(seconds: 5));
        while (reactionsAt(relay).isEmpty) {
          if (DateTime.now().isAfter(deadline)) {
            fail('no reaction arrived at ${relay.name}');
          }
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      }

      test('event reaches own outbox and only the author inbox', () async {
        final target = targetEvent(
          tags: [
            ["p", carol.publicKey],
          ],
        );

        final response = ndk.broadcast.broadcastReaction(
          event: target,
          relayHint: bobInbox.url,
          reaction: "🔥",
        );
        await response.broadcastDoneFuture;
        await waitForReaction(aliceOutbox);
        await waitForReaction(bobInbox);
        await Future<void>.delayed(const Duration(milliseconds: 200));

        final received = reactionsAt(bobInbox).single;
        expect(received.content, "🔥");
        expect(received.id, response.publishEvent.id);
        expect(
          received.tags,
          Reaction.tagsFor(target, relayHint: bobInbox.url),
        );
        expect(reactionsAt(carolInbox), isEmpty);
      });

      test('eventId keeps tagging only the id', () async {
        final target = targetEvent();

        final response = ndk.broadcast.broadcastReaction(eventId: target.id);
        await response.broadcastDoneFuture;

        expect(response.publishEvent.content, "+");
        expect(response.publishEvent.tags, [
          ["e", target.id],
        ]);
      });

      test('customRelays bypass the author inbox', () async {
        final response = ndk.broadcast.broadcastReaction(
          event: targetEvent(),
          customRelays: [carolInbox.url],
        );
        await response.broadcastDoneFuture;
        await Future<void>.delayed(const Duration(milliseconds: 200));

        expect(reactionsAt(carolInbox), hasLength(1));
        expect(reactionsAt(bobInbox), isEmpty);
        expect(reactionsAt(aliceOutbox), isEmpty);
      });

      test('rejects ambiguous targets', () {
        final target = targetEvent();

        expect(
          () => ndk.broadcast.broadcastReaction(),
          throwsA(isA<ArgumentError>()),
        );
        expect(
          () => ndk.broadcast.broadcastReaction(
            event: target,
            eventId: target.id,
          ),
          throwsA(isA<ArgumentError>()),
        );
        expect(
          () => ndk.broadcast.broadcastReaction(
            eventId: target.id,
            relayHint: bobInbox.url,
          ),
          throwsA(isA<ArgumentError>()),
        );
      });
    });
  }
}
