import 'package:ndk/ndk.dart';
import 'package:ndk_core/ndk_core.dart'
    show
        BroadcastPipeline,
        ConnectionSource,
        DirectBroadcastRoutingPolicy,
        PipelineAuth,
        PipelineRelayPool,
        RelayBroadcastResponse,
        WebSocketClientNostrTransportFactory;
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../mocks/mock_relay.dart';

void main() {
  late Account account;
  late PipelineRelayPool pool;
  late PipelineAuth auth;
  late BroadcastPipeline pipeline;

  Future<MockRelay> startRelay({bool requireAuth = false}) async {
    final relay = MockRelay(
      name: 'broadcast relay',
      requireAuthForEvents: requireAuth,
      signEvents: false,
    );
    await relay.startServer();
    addTearDown(relay.stopServer);
    return relay;
  }

  Future<List<RelayBroadcastResponse>> send(
    List<String> relays, {
    AuthPolicy? authPolicy,
  }) => pipeline
      .broadcast(
        event: Nip01Event(
          pubKey: account.pubkey,
          kind: 1,
          tags: const [],
          content: 'pipeline',
        ),
        signer: account.signer,
        timeout: const Duration(seconds: 10),
        explicitRelays: relays,
        auth: authPolicy,
      )
      .broadcastDoneFuture;

  setUp(() {
    final keyPair = Bip340.generatePrivateKey();
    account = Account(
      type: AccountType.privateKey,
      pubkey: keyPair.publicKey,
      signer: Bip340EventSigner(
        privateKey: keyPair.privateKey,
        publicKey: keyPair.publicKey,
      ),
    );
    pool = PipelineRelayPool(
      transportFactory: WebSocketClientNostrTransportFactory(),
    );
    auth = PipelineAuth(
      openConnection: (key, {source = ConnectionSource.explicit}) =>
          pool.connect(key, connectionSource: source),
      sendAuthEvent: pool.sendAuth,
      generationOf: pool.generationOf,
    );
    pool.attachAuth(auth);
    pipeline = BroadcastPipeline(
      pool: pool,
      auth: auth,
      routingPolicy: DirectBroadcastRoutingPolicy(defaultRelays: const []),
    );
  });

  tearDown(() async {
    pipeline.dispose();
    await auth.dispose();
    await pool.closeAll();
  });

  test('delivers to live relays and reports a dead one quickly', () async {
    final first = await startRelay();
    final second = await startRelay();
    final dead = MockRelay(name: 'dead relay');
    await dead.startServer();
    final deadUrl = dead.url;
    await dead.stopServer();

    final stopwatch = Stopwatch()..start();
    final result = await send([first.url, deadUrl, second.url]);

    expect(result.map((r) => r.broadcastSuccessful), [true, false, true]);
    expect(result[1].msg, contains('could not connect'));
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 3)));
  });

  for (final (name, policy, delivered, auths)
      in <(String, AuthPolicy Function(Account), bool, int)>[
        ('never', (_) => const AuthPolicy.never(), false, 0),
        ('allow', AuthPolicy.allow, true, 1),
        ('require', AuthPolicy.require, true, 1),
      ]) {
    test('a relay that requires AUTH, under $name', () async {
      final relay = await startRelay(requireAuth: true);
      final result = await send([relay.url], authPolicy: policy(account));

      expect(result.single.broadcastSuccessful, delivered);
      expect(relay.acceptedAuths, auths);
      expect(
        relay.eventsNotAuthenticatedAs(account.pubkey),
        name == 'require' ? isEmpty : isNotEmpty,
      );
    });
  }

  test('a dropped socket does not lose the next broadcast', () async {
    final relay = await startRelay();
    expect((await send([relay.url])).single.broadcastSuccessful, isTrue);

    await relay.closeClientSockets();
    expect((await send([relay.url])).single.broadcastSuccessful, isTrue);
  });
}
