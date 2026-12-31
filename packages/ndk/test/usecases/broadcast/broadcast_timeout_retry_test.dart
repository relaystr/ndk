import 'package:ndk/entities.dart' show Nip65;
import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../../mocks/mock_event_verifier.dart';
import '../../mocks/mock_relay.dart';

void main() {
  late MemCacheManager cache;

  setUp(() => cache = MemCacheManager());

  Ndk ndkWith({
    NdkEngine engine = NdkEngine.RELAY_SETS,
    List<String> bootstrapRelays = const [],
  }) {
    final ndk = Ndk(
      NdkConfig(
        eventVerifier: MockEventVerifier(),
        cache: cache,
        engine: engine,
        bootstrapRelays: bootstrapRelays,
        pendingDeliveryRetryInterval: const Duration(seconds: 1),
      ),
    );
    addTearDown(ndk.destroy);
    final key = Bip340.generatePrivateKey();
    ndk.accounts.loginPrivateKey(
      pubkey: key.publicKey,
      privkey: key.privateKey!,
    );
    return ndk;
  }

  Nip01Event eventOf(Ndk ndk, int kind) => Nip01Event(
    pubKey: ndk.accounts.getPublicKey()!,
    kind: kind,
    tags: const [
      ['d', 'article'],
    ],
    content: 'timed out',
  );

  Future<RelayDeliveryState?> stateOf(Nip01Event event) async {
    final targets = await cache.loadRelayDeliveryTargets(eventId: event.id);
    return targets.isEmpty ? null : targets.single.state;
  }

  Future<void> expectAcked(Nip01Event event) async {
    final deadline = DateTime.now().add(const Duration(seconds: 12));
    while (await stateOf(event) != RelayDeliveryState.acked &&
        DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    expect(await stateOf(event), RelayDeliveryState.acked);
  }

  for (final engine in NdkEngine.values) {
    for (final kind in [Nip01Event.kTextNodeKind, 30023]) {
      test('kind $kind is retried after its broadcast timed out '
          '[${engine.name}]', () async {
        final relay = MockRelay(name: 'slow at first');
        await relay.startServer(delayResponse: const Duration(seconds: 3));
        addTearDown(relay.stopServer);
        final ndk = ndkWith(engine: engine, bootstrapRelays: [relay.url]);
        final event = eventOf(ndk, kind);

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

        await expectAcked(event);
      });
    }
  }

  for (final online in [true, false]) {
    test('a relay list saved without waiting for an answer is delivered to a '
        'relay that is ${online ? 'online' : 'offline at first'}', () async {
      final relay = MockRelay(name: 'relay');
      addTearDown(relay.stopServer);
      if (online) await relay.startServer();
      final ndk = ndkWith();
      final event = eventOf(ndk, Nip65.kKind);

      await ndk.broadcast
          .broadcast(
            nostrEvent: event,
            specificRelays: [relay.url],
            timeout: Duration.zero,
          )
          .broadcastDoneFuture;
      if (!online) await relay.startServer();

      await expectAcked(event);
      expect(relay.receivedEvents.map((e) => e.id), contains(event.id));
    });
  }
}
