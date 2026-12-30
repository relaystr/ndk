import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../helpers/test_ndk.dart';
import '../mocks/mock_event_verifier.dart';
import '../mocks/mock_relay.dart';

void main() {
  for (final engine in NdkEngine.values) {
    authTests(engine);
  }
}

/// The AUTH re-route lives under the engines, so both must reach an
/// authenticated connection the same way.
void authTests(NdkEngine engine) {
  group('NIP-42 auth [${engine.name}]', () {
    test(
      'request on auth-required relay should return events after AUTH',
      () async {
        final key = Bip340.generatePrivateKey();
        final relay = MockRelay(name: "relay", requireAuthForRequests: true);

        final testEvent =
            await Bip340EventSigner(
              privateKey: key.privateKey!,
              publicKey: key.publicKey,
            ).sign(
              Nip01Event(
                pubKey: key.publicKey,
                kind: Nip01Event.kTextNodeKind,
                tags: [],
                content: "test event",
              ),
            );

        await relay.startServer(textNotes: {key: testEvent});

        final ndk = createTestNdk(
          NdkConfig(
            authHandler: (_, _) async => true,
            eventVerifier: MockEventVerifier(),
            cache: MemCacheManager(),
            bootstrapRelays: [relay.url],
            engine: engine,
          ),
        );

        ndk.accounts.loginPrivateKey(
          pubkey: key.publicKey,
          privkey: key.privateKey!,
        );

        final result = await ndk.requests
            .query(
              filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
              explicitRelays: [relay.url],
            )
            .future;

        expect(result, isNotEmpty);
        expect(result.first.content, "test event");

        await ndk.destroy();
        await relay.stopServer();
      },
    );

    test(
      'broadcast on auth-required relay should succeed after AUTH',
      () async {
        final key = Bip340.generatePrivateKey();
        final relay = MockRelay(name: "relay", requireAuthForEvents: true);

        await relay.startServer();

        final ndk = createTestNdk(
          NdkConfig(
            authHandler: (_, _) async => true,
            eventVerifier: MockEventVerifier(),
            cache: MemCacheManager(),
            bootstrapRelays: [relay.url],
            engine: engine,
          ),
        );

        ndk.accounts.loginPrivateKey(
          pubkey: key.publicKey,
          privkey: key.privateKey!,
        );

        final event = Nip01Event(
          pubKey: key.publicKey,
          kind: Nip01Event.kTextNodeKind,
          tags: [],
          content: "test broadcast",
        );

        final result = await ndk.broadcast
            .broadcast(nostrEvent: event, specificRelays: [relay.url])
            .broadcastDoneFuture;

        expect(result.any((r) => r.broadcastSuccessful), isTrue);

        await ndk.destroy();
        await relay.stopServer();
      },
    );

    test(
      'gift wrap broadcast on auth-required relay should authenticate as sender',
      timeout: const Timeout(Duration(seconds: 5)),
      () async {
        final senderKey = Bip340.generatePrivateKey();
        final recipientKey = Bip340.generatePrivateKey();
        final relay = MockRelay(
          name: "gift wrap auth relay",
          requireAuthForEvents: true,
        );

        await relay.startServer();

        final ndk = createTestNdk(
          NdkConfig(
            authHandler: (_, _) async => true,
            eventVerifier: MockEventVerifier(),
            cache: MemCacheManager(),
            bootstrapRelays: [relay.url],
            defaultBroadcastTimeout: const Duration(seconds: 2),
            engine: engine,
          ),
        );

        addTearDown(() async {
          await ndk.destroy();
          await relay.stopServer();
        });

        ndk.accounts.loginPrivateKey(
          pubkey: senderKey.publicKey,
          privkey: senderKey.privateKey!,
        );

        final rumor = await ndk.giftWrap.createRumor(
          content: "gift wrap auth-required broadcast",
          kind: Nip01Event.kTextNodeKind,
          tags: [
            ["p", recipientKey.publicKey],
          ],
        );
        final giftWrap = await ndk.giftWrap.toGiftWrap(
          rumor: rumor,
          recipientPubkey: recipientKey.publicKey,
        );

        final result = await ndk.broadcast
            .broadcast(nostrEvent: giftWrap, specificRelays: [relay.url])
            .broadcastDoneFuture;

        expect(result.any((r) => r.broadcastSuccessful), isTrue);
      },
    );

    test(
      'concurrent gift wraps share authenticated retry without losing one',
      timeout: const Timeout(Duration(seconds: 5)),
      () async {
        final senderKey = Bip340.generatePrivateKey();
        final recipientKey = Bip340.generatePrivateKey();
        final relay = MockRelay(
          name: "concurrent gift wrap auth relay",
          requireAuthForEvents: true,
        );
        await relay.startServer();

        final ndk = createTestNdk(
          NdkConfig(
            authHandler: (_, _) async => true,
            eventVerifier: MockEventVerifier(),
            cache: MemCacheManager(),
            bootstrapRelays: [relay.url],
            defaultBroadcastTimeout: const Duration(seconds: 2),
            engine: engine,
          ),
        );
        addTearDown(() async {
          await ndk.destroy();
          await relay.stopServer();
        });
        ndk.accounts.loginPrivateKey(
          pubkey: senderKey.publicKey,
          privkey: senderKey.privateKey!,
        );

        Future<Nip01Event> wrap(String content) async {
          final rumor = await ndk.giftWrap.createRumor(
            content: content,
            kind: Nip01Event.kTextNodeKind,
            tags: [
              ["p", recipientKey.publicKey],
            ],
          );
          return ndk.giftWrap.toGiftWrap(
            rumor: rumor,
            recipientPubkey: recipientKey.publicKey,
          );
        }

        final wraps = await Future.wait([wrap('one'), wrap('two')]);
        final broadcasts = wraps
            .map(
              (event) => ndk.broadcast
                  .broadcast(nostrEvent: event, specificRelays: [relay.url])
                  .broadcastDoneFuture,
            )
            .toList();
        final results = await Future.wait(broadcasts);

        expect(
          results.every(
            (result) => result.any((response) => response.broadcastSuccessful),
          ),
          isTrue,
        );
        for (final event in wraps) {
          expect(
            relay.receivedEvents
                .where((received) => received.id == event.id)
                .length,
            greaterThanOrEqualTo(2),
          );
        }
      },
    );

    test(
      'request should complete when relay requires auth but sends no challenge',
      timeout: const Timeout(Duration(seconds: 5)),
      () async {
        final key = Bip340.generatePrivateKey();
        final relay = MockRelay(
          name: "relay auth no challenge",
          requireAuthForRequests: true,
          sendAuthChallenge: false,
        );

        await relay.startServer();

        final ndk = createTestNdk(
          NdkConfig(
            eventVerifier: MockEventVerifier(),
            cache: MemCacheManager(),
            bootstrapRelays: [relay.url],
            engine: engine,
          ),
        );

        final result = await ndk.requests
            .query(
              filter: Filter(
                kinds: [Nip01Event.kTextNodeKind],
                authors: [key.publicKey],
              ),
            )
            .future;

        expect(result, isEmpty);

        await ndk.destroy();
        await relay.stopServer();
      },
    );

    test(
      'request completes when an account is available but the relay never challenges',
      timeout: const Timeout(Duration(seconds: 10)),
      () async {
        final key = Bip340.generatePrivateKey();
        final relay = MockRelay(
          name: "relay auth no challenge with account",
          requireAuthForRequests: true,
          sendAuthChallenge: false,
        );

        await relay.startServer();

        final ndk = createTestNdk(
          NdkConfig(
            authHandler: (_, _) async => true,
            eventVerifier: MockEventVerifier(),
            cache: MemCacheManager(),
            bootstrapRelays: [relay.url],
            engine: engine,
          ),
        );

        ndk.accounts.loginPrivateKey(
          pubkey: key.publicKey,
          privkey: key.privateKey!,
        );

        final result = await ndk.requests
            .query(
              filter: Filter(
                kinds: [Nip01Event.kTextNodeKind],
                authors: [key.publicKey],
              ),
            )
            .future;

        expect(result, isEmpty);
        expect(
          ndk.relays.globalState.relays.keys.where(
            (connectionKey) => connectionKey.pubkey == key.publicKey,
          ),
          isNotEmpty,
          reason: 'the request must still have reached a bound connection',
        );

        await ndk.destroy();
        await relay.stopServer();
      },
    );
  });
}
