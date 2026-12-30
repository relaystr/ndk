import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../helpers/test_ndk.dart';
import '../mocks/mock_event_verifier.dart';
import '../mocks/mock_relay.dart';
import '../mocks/mock_slow_signer.dart';

void main() {
  test(
    'broadcast with slow signer should not timeout during signing',
    timeout: Timeout(Duration(seconds: 60)),
    () async {
      final key = Bip340.generatePrivateKey();
      final relay = MockRelay(name: "relay");
      await relay.startServer();

      final ndk = createTestNdk(
        NdkConfig(
          eventVerifier: MockEventVerifier(),
          cache: MemCacheManager(),
          bootstrapRelays: [relay.url],
        ),
      );
      await ndk.relays.seedRelaysConnected;

      ndk.accounts.loginExternalSigner(
        signer: MockSlowSigner(
          innerSigner: Bip340EventSigner(
            privateKey: key.privateKey!,
            publicKey: key.publicKey,
          ),
          delay: const Duration(seconds: 4),
        ),
      );

      final event = Nip01Event(
        pubKey: key.publicKey,
        kind: Nip01Event.kTextNodeKind,
        tags: [],
        content: "test",
      );

      // timeout (2s) < signing (4s) → should fail without fix
      final result = await ndk.broadcast
          .broadcast(
            nostrEvent: event,
            specificRelays: [relay.url],
            timeout: const Duration(seconds: 2),
          )
          .broadcastDoneFuture;

      expect(result.any((r) => r.broadcastSuccessful), isTrue);

      await ndk.destroy();
      await relay.stopServer();
    },
  );

  test(
    'request with AUTH should not timeout during signing',
    timeout: Timeout(Duration(seconds: 60)),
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
        ),
      );
      await ndk.relays.seedRelaysConnected;

      ndk.accounts.loginExternalSigner(
        signer: MockSlowSigner(
          innerSigner: Bip340EventSigner(
            privateKey: key.privateKey!,
            publicKey: key.publicKey,
          ),
          delay: const Duration(seconds: 4),
        ),
      );

      // timeout (2s) < signing (4s) → should fail without fix
      final result = await ndk.requests
          .query(
            filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
            explicitRelays: [relay.url],
            timeout: const Duration(seconds: 2),
          )
          .future;

      expect(result, isNotEmpty);

      await ndk.destroy();
      await relay.stopServer();
    },
  );
}
