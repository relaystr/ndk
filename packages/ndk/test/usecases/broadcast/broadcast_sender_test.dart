import 'package:ndk_core/domain_layer/entities/broadcast_state.dart';
import 'package:ndk_core/domain_layer/entities/global_state.dart';
import 'package:ndk/domain_layer/usecases/broadcast/broadcast_sender.dart';
import 'package:ndk_core/domain_layer/usecases/engines/network_engine.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/ndk_core.dart'
    show
        BroadcastPipeline,
        ConnectionSource,
        PipelineAuth,
        PipelineRelayPool,
        WebSocketClientNostrTransportFactory;
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../../mocks/mock_relay.dart';

void main() {
  test('leaves no in-flight state behind when there is no signer', () async {
    final cache = MemCacheManager();
    final sender = BroadcastSender(
      globalState: GlobalState(),
      eventStore: cache,
      networkEngine: _UnreachableNetworkEngine(),
      accounts: Accounts(const Bip340EventSignerFactory()),
      considerDonePercent: 1,
      timeout: const Duration(seconds: 1),
      saveToCache: true,
    );
    final unsigned = Nip01Event(
      pubKey: 'pubkey',
      kind: Nip01Event.kTextNodeKind,
      tags: const [],
      content: 'note',
    );

    expect(
      () => sender.broadcast(
        nostrEvent: unsigned,
        specificRelays: const ['wss://relay.example'],
      ),
      throwsA(anything),
    );
    expect(sender.isEventInFlight(unsigned.id), isFalse);
    expect(await cache.loadEvent(unsigned.id), isNull);
  });

  test('a pipeline broadcast is in flight until its last call ends', () async {
    final relay = MockRelay(name: 'slow');
    await relay.startServer(delayResponse: const Duration(milliseconds: 500));
    addTearDown(relay.stopServer);
    final pool = PipelineRelayPool(
      transportFactory: WebSocketClientNostrTransportFactory(),
    );
    addTearDown(pool.closeAll);
    final auth = PipelineAuth(
      openConnection: (key, {source = ConnectionSource.explicit}) =>
          pool.connect(key, connectionSource: source),
      sendAuthEvent: pool.sendAuth,
      generationOf: pool.generationOf,
    );
    pool.attachAuth(auth);
    final pipeline = BroadcastPipeline(
      pool: pool,
      auth: auth,
      routingPolicy: DirectBroadcastRoutingPolicy(defaultRelays: const []),
    );
    addTearDown(pipeline.dispose);
    final key = Bip340.generatePrivateKey();
    final accounts = Accounts(const Bip340EventSignerFactory())
      ..loginPrivateKey(pubkey: key.publicKey, privkey: key.privateKey!);
    final sender = BroadcastSender(
      globalState: GlobalState(),
      eventStore: MemCacheManager(),
      networkEngine: _UnreachableNetworkEngine(),
      accounts: accounts,
      considerDonePercent: 1,
      timeout: const Duration(seconds: 10),
      saveToCache: true,
      pipeline: pipeline,
    );
    final event = Nip01Event(
      pubKey: key.publicKey,
      kind: Nip01Event.kTextNodeKind,
      tags: const [],
      content: 'note',
    );
    Future<void> send({Duration? timeout}) => sender
        .broadcast(
          nostrEvent: event,
          specificRelays: [relay.url],
          timeout: timeout,
        )
        .broadcastDoneFuture;

    final answered = send();
    await send(timeout: const Duration(milliseconds: 100));
    expect(sender.isEventInFlight(event.id), isTrue);

    await answered;
    expect(sender.isEventInFlight(event.id), isFalse);
  });
}

class _UnreachableNetworkEngine implements NetworkEngine {
  @override
  void handleRequest(requestState) {
    throw UnimplementedError();
  }

  @override
  NdkBroadcastResponse handleEventBroadcast({
    required Nip01Event nostrEvent,
    required EventSigner? signer,
    required BroadcastState broadcastState,
    Iterable<String>? specificRelays,
  }) {
    throw UnimplementedError();
  }
}
