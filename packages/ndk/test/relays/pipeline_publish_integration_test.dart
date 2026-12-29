import 'package:ndk/ndk.dart';
import 'package:ndk_core/ndk_core.dart'
    show
        ConnectionSource,
        PipelineAuth,
        PipelineRelayPool,
        RelayPublishStatus,
        WebSocketClientNostrTransportFactory;
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:ndk_core/shared/nips/nip01/key_pair.dart';
import 'package:test/test.dart';

import '../mocks/mock_relay.dart';

const _timeout = Duration(seconds: 3);

void main() {
  late KeyPair keyPair;
  late Account account;
  late PipelineRelayPool pool;
  late PipelineAuth auth;

  Future<Nip01Event> signedNote(String content) => account.signer.sign(
    Nip01Event(
      pubKey: keyPair.publicKey,
      kind: 1,
      tags: const [],
      content: content,
    ),
  );

  Future<MockRelay> startRelay({bool requireAuth = false}) async {
    final relay = MockRelay(
      name: 'publish relay',
      requireAuthForEvents: requireAuth,
      signEvents: false,
    );
    await relay.startServer();
    addTearDown(relay.stopServer);
    return relay;
  }

  setUp(() {
    keyPair = Bip340.generatePrivateKey();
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
  });

  tearDown(() async {
    await auth.dispose();
    await pool.closeAll();
  });

  test('a relay accepts and rejects over a real socket', () async {
    final relay = await startRelay();
    final key = RelayConnectionKey.anonymous(relay.url);

    final accepted = await pool.publish(
      key,
      await signedNote('accepted'),
      timeout: _timeout,
    );
    expect(accepted.status, RelayPublishStatus.accepted);

    relay
      ..rejectFirstEventPublishes = 1
      ..rejectEventMessage = 'blocked: not today';
    final rejected = await pool.publish(
      key,
      await signedNote('rejected'),
      timeout: _timeout,
    );
    expect(rejected.status, RelayPublishStatus.rejected);
    expect(rejected.message, 'blocked: not today');
  });

  test('AUTH and EVENT answers do not mix', () async {
    final relay = await startRelay(requireAuth: true);
    final event = await signedNote('needs auth');

    final refused = await pool.publish(
      RelayConnectionKey.anonymous(relay.url),
      event,
      timeout: _timeout,
    );
    expect(refused.status, RelayPublishStatus.rejected);
    expect(refused.message, startsWith('auth-required'));

    final bound = await auth.openBound(relay.url, account);
    expect(bound, isNotNull);
    expect(await auth.authenticateConnection(bound!), isTrue);

    final (anonymous, authenticated) = await (
      pool.publish(
        RelayConnectionKey.anonymous(relay.url),
        event,
        timeout: _timeout,
      ),
      pool.publish(bound, event, timeout: _timeout),
    ).wait;
    expect(anonymous.status, RelayPublishStatus.rejected);
    expect(authenticated.status, RelayPublishStatus.accepted);
    expect(relay.acceptedAuths, 1);
  });

  test('publishing works again after the relay dropped the socket', () async {
    final relay = await startRelay();
    final key = RelayConnectionKey.anonymous(relay.url);
    final event = await signedNote('survives');
    await pool.publish(key, event, timeout: _timeout);
    final generation = pool.generationOf(key);

    await relay.closeClientSockets();
    final deadline = DateTime.now().add(_timeout);
    while (pool.generationOf(key) == generation) {
      if (DateTime.now().isAfter(deadline)) fail('the drop went unnoticed');
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    final again = await pool.publish(key, event, timeout: _timeout);
    expect(again.status, RelayPublishStatus.accepted);
  });
}
