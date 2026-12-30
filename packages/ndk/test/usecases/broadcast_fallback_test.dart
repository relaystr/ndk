import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../helpers/test_ndk.dart';
import '../mocks/mock_event_verifier.dart';
import '../mocks/mock_relay.dart';

void main() {
  final alice = Bip340.generatePrivateKey();
  final bob = Bip340.generatePrivateKey();

  Nip01Event note(String content) => Nip01Event(
    pubKey: alice.publicKey,
    kind: Nip01Event.kTextNodeKind,
    tags: [],
    content: content,
  );

  final Map<String, Future<void> Function(Ndk ndk, MockRelay relay)> contacts =
      {
        'a reaction to its user': (ndk, relay) => ndk.broadcast
            .broadcastReaction(
              event: Nip01Event(
                pubKey: bob.publicKey,
                kind: Nip01Event.kTextNodeKind,
                tags: [],
                content: "target",
              ),
            )
            .broadcastDoneFuture,
        'a broadcast to specific relays': (ndk, relay) => ndk.broadcast
            .broadcast(
              nostrEvent: note("specific"),
              specificRelays: [relay.url],
            )
            .broadcastDoneFuture,
        'a query to explicit relays': (ndk, relay) => ndk.requests
            .query(
              filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
              explicitRelays: [relay.url],
            )
            .future,
      };

  for (final engine in NdkEngine.values) {
    group('broadcast without a cached relay list $engine', () {
      late MockRelay bootstrapRelay;
      late MockRelay otherRelay;
      late Ndk ndk;

      setUp(() async {
        bootstrapRelay = MockRelay(name: "bootstrap");
        otherRelay = MockRelay(name: "other");
        await Future.wait([
          bootstrapRelay.startServer(),
          otherRelay.startServer(),
        ]);

        final cache = MemCacheManager();
        await cache.saveUserRelayList(
          UserRelayList.fromNip65(
            Nip65(
              pubKey: bob.publicKey,
              relays: {otherRelay.url: ReadWriteMarker.readOnly},
              createdAt: Nip01Event.secondsSinceEpoch(),
            ),
          ),
        );

        ndk = createTestNdk(
          NdkConfig(
            eventVerifier: MockEventVerifier(),
            cache: cache,
            engine: engine,
            bootstrapRelays: [bootstrapRelay.url],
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
          bootstrapRelay.stopServer(),
          otherRelay.stopServer(),
        ]);
      });

      for (final contact in contacts.entries) {
        test('stays on the bootstrap relays after ${contact.key}', () async {
          await contact.value(ndk, otherRelay);
          final deadline = DateTime.now().add(const Duration(seconds: 5));
          while (!ndk.relays.connectedRelays.any(
            (relay) => relay.url == otherRelay.url,
          )) {
            if (DateTime.now().isAfter(deadline)) {
              fail('never connected to ${otherRelay.name}');
            }
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }

          final responses = await ndk.broadcast
              .broadcast(nostrEvent: note("unrelated"), considerDonePercent: 1)
              .broadcastDoneFuture;
          await Future<void>.delayed(const Duration(milliseconds: 200));

          Iterable<Nip01Event> unrelatedAt(MockRelay relay) => relay
              .receivedEvents
              .where((event) => event.content == "unrelated");
          expect(responses.map((response) => response.relayUrl), [
            bootstrapRelay.url,
          ]);
          expect(unrelatedAt(bootstrapRelay), hasLength(1));
          expect(unrelatedAt(otherRelay), isEmpty);
        });
      }
    });
  }
}
