import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../helpers/test_ndk.dart';
import '../mocks/mock_event_verifier.dart';
import '../mocks/mock_relay.dart';

typedef Send = NdkBroadcastResponse Function(
  Broadcast broadcast, {
  Iterable<String>? customRelays,
});

void main() {
  final alice = Bip340.generatePrivateKey();
  final bob = Bip340.generatePrivateKey();
  final carol = Bip340.generatePrivateKey();
  const hint = "wss://relay.example.com";

  Nip01Event bobs(int kind, List<List<String>> tags) =>
      Nip01Utils.signWithPrivateKey(
        event: Nip01Event(
          pubKey: bob.publicKey,
          kind: kind,
          tags: tags,
          content: "target",
        ),
        privateKey: bob.privateKey!,
      );

  final noteInCarolsThread = bobs(1, [
    ["e", "a" * 64, "", "root", carol.publicKey],
    ["p", carol.publicKey],
  ]);
  final article = bobs(30023, [
    ["d", "article"],
    ["p", carol.publicKey],
  ]);

  final interactions = <String, ({int kind, bool reachesCarol, Send send})>{
    'reply': (
      kind: 1,
      reachesCarol: true,
      send: (broadcast, {customRelays}) => broadcast.broadcastReply(
        event: noteInCarolsThread,
        content: "reply",
        relayHint: hint,
        customRelays: customRelays,
      ),
    ),
    'comment': (
      kind: 1111,
      reachesCarol: false,
      send: (broadcast, {customRelays}) => broadcast.broadcastComment(
        event: article,
        content: "comment",
        relayHint: hint,
        customRelays: customRelays,
      ),
    ),
    'quote': (
      kind: 1,
      reachesCarol: false,
      send: (broadcast, {customRelays}) => broadcast.broadcastQuote(
        event: noteInCarolsThread,
        content: "quote",
        relayHint: hint,
        customRelays: customRelays,
      ),
    ),
    'repost': (
      kind: 6,
      reachesCarol: false,
      send: (broadcast, {customRelays}) => broadcast.broadcastRepost(
        event: noteInCarolsThread,
        relayHint: hint,
        customRelays: customRelays,
      ),
    ),
    'generic repost': (
      kind: 16,
      reachesCarol: false,
      send: (broadcast, {customRelays}) => broadcast.broadcastRepost(
        event: article,
        relayHint: hint,
        customRelays: customRelays,
      ),
    ),
  };

  for (final engine in NdkEngine.values) {
    group('interactions $engine', () {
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

      Future<Nip01Event> arrivalAt(MockRelay relay) async {
        final deadline = DateTime.now().add(const Duration(seconds: 5));
        while (relay.receivedEvents.isEmpty) {
          if (DateTime.now().isAfter(deadline)) {
            fail('nothing arrived at ${relay.name}');
          }
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        return relay.receivedEvents.single;
      }

      for (final MapEntry(key: name, value: interaction)
          in interactions.entries) {
        test('$name reaches the inboxes of its recipients', () async {
          final response = interaction.send(ndk.broadcast);
          await response.broadcastDoneFuture;
          await arrivalAt(aliceOutbox);
          final received = await arrivalAt(bobInbox);

          expect(received.id, response.publishEvent.id);
          expect(received.kind, interaction.kind);
          expect(received.pubKey, alice.publicKey);
          if (interaction.reachesCarol) {
            await arrivalAt(carolInbox);
          } else {
            await Future<void>.delayed(const Duration(milliseconds: 200));
            expect(carolInbox.receivedEvents, isEmpty);
          }
        });
      }

      test('customRelays bypass the inboxes', () async {
        for (final interaction in interactions.values) {
          await interaction
              .send(ndk.broadcast, customRelays: [carolInbox.url])
              .broadcastDoneFuture;
        }
        await Future<void>.delayed(const Duration(milliseconds: 200));

        expect(
          carolInbox.receivedEvents.map((event) => event.kind),
          interactions.values.map((interaction) => interaction.kind),
        );
        expect(bobInbox.receivedEvents, isEmpty);
        expect(aliceOutbox.receivedEvents, isEmpty);
      });
    });
  }
}
