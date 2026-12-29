import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../../mocks/mock_event_verifier.dart';
import '../../mocks/mock_relay.dart';

void main() {
  for (final engine in NdkEngine.values) {
    for (final kind in [Nip01Event.kTextNodeKind, 30023]) {
      test('kind $kind is retried after its broadcast timed out '
          '[${engine.name}]', () async {
        final relay = MockRelay(name: 'slow at first');
        await relay.startServer(delayResponse: const Duration(seconds: 3));
        addTearDown(relay.stopServer);
        final cache = MemCacheManager();
        final ndk = Ndk(
          NdkConfig(
            eventVerifier: MockEventVerifier(),
            cache: cache,
            engine: engine,
            bootstrapRelays: [relay.url],
            pendingDeliveryRetryInterval: const Duration(seconds: 1),
          ),
        );
        addTearDown(ndk.destroy);
        final key = Bip340.generatePrivateKey();
        ndk.accounts.loginPrivateKey(
          pubkey: key.publicKey,
          privkey: key.privateKey!,
        );
        final event = Nip01Event(
          pubKey: key.publicKey,
          kind: kind,
          tags: const [
            ['d', 'article'],
          ],
          content: 'timed out',
        );

        final result = await ndk.broadcast
            .broadcast(
              nostrEvent: event,
              specificRelays: [relay.url],
              timeout: const Duration(milliseconds: 300),
            )
            .broadcastDoneFuture;
        expect(result.single.broadcastSuccessful, isFalse);

        await relay.stopServer();
        await relay.startServer();

        final deadline = DateTime.now().add(const Duration(seconds: 12));
        RelayDeliveryState? state;
        while (state != RelayDeliveryState.acked &&
            DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          final targets = await cache.loadRelayDeliveryTargets(
            eventId: event.id,
          );
          state = targets.single.state;
        }
        expect(state, RelayDeliveryState.acked);
      });
    }
  }
}
