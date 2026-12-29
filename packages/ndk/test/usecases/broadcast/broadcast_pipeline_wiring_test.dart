import 'package:ndk/entities.dart' show RelayBroadcastResponse;
import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:ndk_core/shared/nips/nip01/key_pair.dart';
import 'package:test/test.dart';

import '../../mocks/mock_event_verifier.dart';
import '../../mocks/mock_relay.dart';

void main() {
  late KeyPair key;
  late MemCacheManager cache;

  setUp(() {
    key = Bip340.generatePrivateKey();
    cache = MemCacheManager();
  });

  Ndk ndkWith({
    NdkEngine engine = NdkEngine.RELAY_SETS,
    List<String> bootstrapRelays = const [],
    BroadcastRoutingPolicy? routingPolicy,
    bool useRequestPipeline = false,
    Duration retryInterval = const Duration(minutes: 5),
  }) {
    final ndk = Ndk(
      NdkConfig(
        eventVerifier: MockEventVerifier(),
        cache: cache,
        engine: engine,
        bootstrapRelays: bootstrapRelays,
        useBroadcastPipeline: true,
        useRequestPipeline: useRequestPipeline,
        broadcastRoutingPolicy: routingPolicy,
        pendingDeliveryRetryInterval: retryInterval,
      ),
    );
    addTearDown(ndk.destroy);
    ndk.accounts.loginPrivateKey(
      pubkey: key.publicKey,
      privkey: key.privateKey!,
    );
    return ndk;
  }

  Future<MockRelay> startRelay(String name, {int rejectFirst = 0}) async {
    final relay = MockRelay(name: name, rejectFirstEventPublishes: rejectFirst);
    await relay.startServer();
    addTearDown(relay.stopServer);
    return relay;
  }

  Nip01Event event({
    int kind = 1,
    int createdAt = 1700000000,
    String content = 'note',
    List<List<String>> tags = const [],
  }) => Nip01Event(
    pubKey: key.publicKey,
    kind: kind,
    tags: tags,
    content: content,
    createdAt: createdAt,
  );

  Iterable<String> received(MockRelay relay) =>
      relay.receivedEvents.map((event) => event.id);

  Future<void> eventually(Future<bool> Function() condition) async {
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (!await condition()) {
      if (DateTime.now().isAfter(deadline)) fail('did not happen in time');
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  for (final engine in NdkEngine.values) {
    for (final useRequestPipeline in [false, true]) {
      test('publishes to the bootstrap relays by default '
          '[${engine.name}, request pipeline: $useRequestPipeline]', () async {
        final relay = await startRelay('bootstrap');
        final ndk = ndkWith(
          engine: engine,
          bootstrapRelays: [relay.url],
          useRequestPipeline: useRequestPipeline,
        );
        final note = event(
          tags: [
            ['p', 'b' * 64],
          ],
        );

        final result = await ndk.broadcast
            .broadcast(nostrEvent: note)
            .broadcastDoneFuture;

        expect(result.map((r) => (r.relayUrl, r.broadcastSuccessful)), [
          (relay.url, true),
        ]);
        expect(received(relay), [note.id]);
        expect(await cache.loadEventDeliveryRecord(note.id), isNull);
      });
    }
  }

  test('a configured policy routes, but not beyond named relays', () async {
    final chosen = await startRelay('chosen');
    final named = await startRelay('named');
    final ndk = ndkWith(
      routingPolicy: DirectBroadcastRoutingPolicy(defaultRelays: [chosen.url]),
    );
    final routed = event(content: 'routed');
    final explicit = event(content: 'explicit');

    await ndk.broadcast.broadcast(nostrEvent: routed).broadcastDoneFuture;
    await ndk.broadcast
        .broadcast(nostrEvent: explicit, specificRelays: [named.url])
        .broadcastDoneFuture;

    expect(received(chosen), [routed.id]);
    expect(received(named), [explicit.id]);
  });

  test('a superseded replaceable event is not sent', () async {
    final relay = await startRelay('relay');
    final ndk = ndkWith();
    await cache.saveEvent(event(kind: 0, content: 'new', createdAt: 20));

    Future<RelayBroadcastResponse> send(Nip01Event event) async =>
        (await ndk.broadcast
                .broadcast(
                  nostrEvent: event,
                  specificRelays: [relay.url],
                  saveToCache: false,
                )
                .broadcastDoneFuture)
            .single;

    final old = await send(event(kind: 0, content: 'old', createdAt: 10));
    expect(old.msg, 'obsolete replaceable event skipped');
    expect(received(relay), isEmpty);

    final newest = event(kind: 0, content: 'newest', createdAt: 30);
    expect((await send(newest)).broadcastSuccessful, isTrue);
    expect(received(relay), [newest.id]);
  });

  test('a signing error reaches the caller', () async {
    final relay = await startRelay('relay');
    final ndk = ndkWith();
    final broadcast = ndk.broadcast.broadcast(
      nostrEvent: event(),
      specificRelays: [relay.url],
      customSigner: _FailingSigner(key.publicKey),
    );

    await expectLater(broadcast.broadcastDoneFuture, throwsA('no signature'));
    expect(received(relay), isEmpty);
  });

  group('pending delivery', () {
    Future<void> settlesAs(RelayDeliveryState state, Nip01Event event) =>
        eventually(() async {
          final targets = await cache.loadRelayDeliveryTargets(
            eventId: event.id,
          );
          return targets.single.state == state;
        });

    test('a relay the pool reaches again gets what it missed', () async {
      final relay = await startRelay('rejects once', rejectFirst: 1);
      final ndk = ndkWith();
      final missed = event(content: 'missed');

      await ndk.broadcast
          .broadcast(nostrEvent: missed, specificRelays: [relay.url])
          .broadcastDoneFuture;
      await settlesAs(RelayDeliveryState.transientFailure, missed);
      expect(ndk.relays.connectedRelays, isEmpty);

      await relay.closeClientSockets();

      await settlesAs(RelayDeliveryState.acked, missed);
      expect(received(relay), [missed.id, missed.id]);
    });

    test('opening the connection does not resend what is on its way', () async {
      final relay = MockRelay(name: 'slow');
      await relay.startServer(delayResponse: const Duration(milliseconds: 500));
      addTearDown(relay.stopServer);
      final ndk = ndkWith();
      final note = event(content: 'on its way');

      await ndk.broadcast
          .broadcast(nostrEvent: note, specificRelays: [relay.url])
          .broadcastDoneFuture;

      await settlesAs(RelayDeliveryState.acked, note);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      expect(received(relay), [note.id]);
    });

    test('a bootstrap relay that comes up gets it without waiting for the '
        'retry interval', () async {
      final relay = MockRelay(name: 'late');
      addTearDown(relay.stopServer);
      final ndk = ndkWith(bootstrapRelays: [relay.url]);
      final note = event(content: 'offline');

      final result = await ndk.broadcast
          .broadcast(nostrEvent: note, specificRelays: [relay.url])
          .broadcastDoneFuture;
      expect(result.single.broadcastSuccessful, isFalse);

      await relay.startServer();
      await settlesAs(RelayDeliveryState.acked, note);
      expect(received(relay), [note.id]);
    });

    test('the retry interval dials a relay nobody is connected to', () async {
      final relay = MockRelay(name: 'late');
      addTearDown(relay.stopServer);
      final ndk = ndkWith(retryInterval: const Duration(seconds: 1));
      final note = event(content: 'offline');

      await ndk.broadcast
          .broadcast(nostrEvent: note, specificRelays: [relay.url])
          .broadcastDoneFuture;

      await relay.startServer();
      await settlesAs(RelayDeliveryState.acked, note);
      expect(received(relay), [note.id]);
    });

    test('a replaceable event cut off by its timeout stays due', () async {
      final relay = MockRelay(name: 'slow');
      await relay.startServer(delayResponse: const Duration(seconds: 2));
      addTearDown(relay.stopServer);
      final ndk = ndkWith();
      final article = event(
        kind: 30023,
        tags: [
          ['d', 'article'],
        ],
      );

      await ndk.broadcast
          .broadcast(
            nostrEvent: article,
            specificRelays: [relay.url],
            timeout: const Duration(milliseconds: 300),
          )
          .broadcastDoneFuture;

      await settlesAs(RelayDeliveryState.transientFailure, article);
    });
  });
}

class _FailingSigner extends Bip340EventSigner {
  _FailingSigner(String publicKey)
    : super(privateKey: null, publicKey: publicKey);

  @override
  bool canSign() => true;

  @override
  Future<Nip01Event> sign(Nip01Event event) => throw 'no signature';
}
