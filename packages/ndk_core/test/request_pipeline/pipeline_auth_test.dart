import 'dart:async';
import 'dart:convert';

import 'package:ndk_core/ndk_core.dart';
import 'package:test/test.dart';

const _url = 'wss://auth.test';

class _Accounts implements AuthAccounts {
  @override
  final Map<String, Account> accounts;

  _Accounts(Account account) : accounts = {account.pubkey: account};

  @override
  Account? getLoggedAccount() => null;
}

class _SlowSigner extends Bip340EventSigner {
  final signing = Completer<void>();
  final release = Completer<void>();

  _SlowSigner(KeyPair keyPair)
    : super(privateKey: keyPair.privateKey, publicKey: keyPair.publicKey);

  @override
  Future<Nip01Event> sign(Nip01Event event) async {
    signing.complete();
    await release.future;
    return super.sign(event);
  }
}

class _Pauses implements TimeoutPausable {
  int paused = 0;

  @override
  void pauseTimeout() => paused++;

  @override
  void resumeTimeout() => paused--;
}

void main() {
  late KeyPair keyPair;
  late Account account;
  late RelayConnectionKey key;
  late List<Nip01Event> sentAuths;
  late int generation;
  late PipelineAuth auth;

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
    key = RelayConnectionKey.authenticated(_url, account.pubkey);
    sentAuths = [];
    generation = 1;
    auth = PipelineAuth(
      accounts: _Accounts(account),
      openConnection: (key, {source = ConnectionSource.explicit}) async => true,
      sendAuthEvent: (connectionKey, event) async {
        sentAuths.add(event);
        // The relay accepts the AUTH asynchronously, as a real socket would.
        auth.handleFrame(connectionKey, jsonEncode(['OK', event.id, true, '']));
      },
      generationOf: (_) => generation,
    );
  });

  tearDown(() => auth.dispose());

  test('stores a challenge, signs AUTH and waits for OK', () async {
    expect(auth.handleFrame(key, jsonEncode(['AUTH', 'challenge-1'])), isTrue);

    final accepted = await auth.authenticateConnection(key);

    expect(accepted, isTrue);
    expect(auth.isAuthenticated(key), isTrue);
    expect(sentAuths, hasLength(1));
    expect(sentAuths.single.kind, AuthEvent.KIND);
    expect(
      sentAuths.single.tags,
      containsAll([
        ['relay', _url],
        ['challenge', 'challenge-1'],
      ]),
    );
    expect(sentAuths.single.sig, isNotNull);
  });

  test('the timeout stands still while signing, not for the relay', () async {
    final signer = _SlowSigner(keyPair);
    final slow = PipelineAuth(
      accounts: _Accounts(
        Account(
          type: AccountType.privateKey,
          pubkey: keyPair.publicKey,
          signer: signer,
        ),
      ),
      openConnection: (key, {source = ConnectionSource.explicit}) async => true,
      sendAuthEvent: (connectionKey, event) async => sentAuths.add(event),
      generationOf: (_) => generation,
    );
    addTearDown(slow.dispose);
    final first = _Pauses();
    final second = _Pauses();

    final accepted = slow.authenticateConnection(key, pausing: first);
    await Future<void>.delayed(Duration.zero);
    expect(first.paused, 0);

    slow.handleFrame(key, jsonEncode(['AUTH', 'challenge-1']));
    await signer.signing.future;
    expect(first.paused, 1);
    final joined = slow.authenticateConnection(key, pausing: second);
    expect(second.paused, 1);

    signer.release.complete();
    while (sentAuths.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect((first.paused, second.paused), (0, 0));

    slow.handleFrame(key, jsonEncode(['OK', sentAuths.single.id, true, '']));
    expect(await Future.wait([accepted, joined]), [true, true]);
    expect((first.paused, second.paused), (0, 0));
  });

  test('an AUTH OK with a non-text message still answers', () async {
    final hostile = PipelineAuth(
      accounts: _Accounts(account),
      openConnection: (key, {source = ConnectionSource.explicit}) async => true,
      sendAuthEvent: (connectionKey, event) async => sentAuths.add(event),
      generationOf: (_) => generation,
    );
    addTearDown(hostile.dispose);
    hostile.handleFrame(key, jsonEncode(['AUTH', 'challenge-1']));
    final accepted = hostile.authenticateConnection(key);
    while (sentAuths.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }

    expect(
      hostile.handleFrame(
        key,
        jsonEncode(['OK', sentAuths.single.id, false, 42]),
      ),
      isTrue,
    );
    expect(await accepted, isFalse);
  });

  test('never authenticates an anonymous connection', () async {
    final anonymous = RelayConnectionKey.anonymous(_url);
    expect(
      auth.handleFrame(anonymous, jsonEncode(['AUTH', 'challenge'])),
      isTrue,
    );
    expect(await auth.authenticateConnection(anonymous), isFalse);
    expect(sentAuths, isEmpty);
  });

  test('transport changes invalidate authentication state', () async {
    auth.handleFrame(key, jsonEncode(['AUTH', 'challenge-1']));
    expect(await auth.authenticateConnection(key), isTrue);
    expect(auth.isAuthenticated(key), isTrue);

    generation++;
    auth.onTransportChanged(key);

    expect(auth.isAuthenticated(key), isFalse);
  });

  test('auth handler denial prevents opening a bound connection', () async {
    final denied = PipelineAuth(
      accounts: null,
      authHandler: (url, pubkey) async => false,
      openConnection: (key, {source = ConnectionSource.explicit}) async {
        fail('a denied identity must not open a connection');
      },
      sendAuthEvent: (key, event) async {},
      generationOf: (_) => generation,
    );
    addTearDown(denied.dispose);

    final selected = await denied.initialKeyFor(
      _url,
      AuthPolicy.require(account),
    );
    expect(selected, isNull);
  });
}
