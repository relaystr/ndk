import 'dart:async';
import 'dart:convert';

import 'package:ndk/data_layer/repositories/signers/nip46_event_signer.dart';
import 'package:ndk/domain_layer/usecases/bunkers/models/bunker_request.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../mocks/mock_relay.dart';

void main() {
  late MockRelay relay;
  late Ndk ndk;

  final isCancelled = throwsA(isA<SignerRequestCancelledException>());

  String bunkerUrl() =>
      'bunker://${MockRelay.remoteSignerPublicKey}'
      '?relay=${relay.url}&secret=s3cret';

  Future<void> waitUntil(bool Function() condition) async {
    while (!condition()) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  Future<void> subscriptionOpened() =>
      waitUntil(() => relay.activeSubscriptionCount > 0);

  Future<void> subscriptionsClosed() =>
      waitUntil(() => relay.activeSubscriptionCount == 0);

  setUp(() async {
    relay = MockRelay(name: 'nip46-connect-relay');
    await relay.startServer();

    ndk = Ndk(
      NdkConfig(
        cache: MemCacheManager(),
        eventVerifier: Bip340EventVerifier(),
        bootstrapRelays: [relay.url],
      ),
    );
    await ndk.relays.seedRelaysConnected;
  });

  tearDown(() async {
    await ndk.destroy();
    await relay.stopServer();
  });

  group('connectWithBunkerUrl', () {
    test('throws when the bunker refuses', () async {
      relay.nip46Responses['connect'] = {'error': 'denied by the user'};

      await expectLater(
        ndk.bunkers.connectWithBunkerUrl(bunkerUrl()),
        throwsA(
          isA<SignerRequestRejectedException>().having(
            (e) => e.originalMessage,
            'originalMessage',
            'denied by the user',
          ),
        ),
      );
      await subscriptionsClosed();
    });

    test('accepts an ack that carries an empty error', () async {
      relay.nip46Responses['connect'] = {'result': 'ack', 'error': ''};

      final connection = await ndk.bunkers.connectWithBunkerUrl(bunkerUrl());

      expect(connection?.remotePubkey, MockRelay.remoteSignerPublicKey);
    });

    test('accepts the secret as an answer', () async {
      relay.nip46Responses['connect'] = {'result': 's3cret'};

      final connection = await ndk.bunkers.connectWithBunkerUrl(bunkerUrl());

      expect(connection?.remotePubkey, MockRelay.remoteSignerPublicKey);
      await subscriptionsClosed();
    });

    test('keeps waiting after an auth_url, until cancelled', () async {
      relay.nip46Responses['connect'] = {
        'result': 'auth_url',
        'error': 'https://signer.example/auth',
      };
      final cancel = Completer<void>();
      final authUrls = <String>[];

      await expectLater(
        ndk.bunkers.connectWithBunkerUrl(
          bunkerUrl(),
          authCallback: (url) {
            authUrls.add(url);
            cancel.complete();
          },
          cancelSignal: cancel.future,
        ),
        isCancelled,
      );
      expect(authUrls, ['https://signer.example/auth']);
      await subscriptionsClosed();
    });

    test('stops when cancelled without an answer', () async {
      relay.nip46Responses['connect'] = null;
      final cancel = Completer<void>();

      final connecting = expectLater(
        ndk.bunkers.connectWithBunkerUrl(
          bunkerUrl(),
          cancelSignal: cancel.future,
        ),
        isCancelled,
      );
      await subscriptionOpened();
      cancel.complete();

      await connecting;
      await subscriptionsClosed();
    });

    test('stops when cancelSignal completes with an error', () async {
      relay.nip46Responses['connect'] = null;

      await expectLater(
        ndk.bunkers.connectWithBunkerUrl(
          bunkerUrl(),
          cancelSignal: Future<void>.error(StateError('closed')),
        ),
        isCancelled,
      );
      await subscriptionsClosed();
    });
  });

  group('connectWithNostrConnect', () {
    final signerKeys = Bip340.generatePrivateKey();
    final signer = Bip340EventSigner(
      privateKey: signerKeys.privateKey,
      publicKey: signerKeys.publicKey,
    );

    Future<void> answer(NostrConnect nostrConnect, String content) async {
      final event = await signer.sign(
        Nip01Event(
          pubKey: signerKeys.publicKey,
          kind: BunkerRequest.kKind,
          tags: [
            ['p', nostrConnect.keyPair.publicKey],
          ],
          content: content,
        ),
      );
      await ndk.broadcast
          .broadcast(nostrEvent: event, specificRelays: [relay.url])
          .broadcastDoneFuture;
    }

    test('stops when cancelled', () async {
      final cancel = Completer<void>();

      final connecting = expectLater(
        ndk.bunkers.connectWithNostrConnect(
          NostrConnect(relays: [relay.url]),
          cancelSignal: cancel.future,
        ),
        isCancelled,
      );
      await subscriptionOpened();
      cancel.complete();

      await connecting;
      await subscriptionsClosed();
    });

    test('ignores unreadable events', () async {
      final nostrConnect = NostrConnect(relays: [relay.url]);
      final connecting = ndk.bunkers.connectWithNostrConnect(nostrConnect);
      await subscriptionOpened();

      Future<String> encrypted(String plaintext) async =>
          (await signer.encryptNip44(
            plaintext: plaintext,
            recipientPubKey: nostrConnect.keyPair.publicKey,
          ))!;

      await answer(nostrConnect, 'not encrypted');
      await answer(nostrConnect, await encrypted('not json'));
      await answer(nostrConnect, await encrypted('["not an object"]'));
      await answer(
        nostrConnect,
        await encrypted(jsonEncode({'result': nostrConnect.secret})),
      );

      expect((await connecting)?.remotePubkey, signerKeys.publicKey);
      await subscriptionsClosed();
    });
  });

  group('login', () {
    test('can be cancelled while waiting for the public key', () async {
      relay.nip46Responses['get_public_key'] = null;
      final cancel = Completer<void>();

      final login = expectLater(
        ndk.accounts.loginWithBunkerConnection(
          connection: BunkerConnection(
            privateKey: Bip340.generatePrivateKey().privateKey!,
            remotePubkey: MockRelay.remoteSignerPublicKey,
            relays: [relay.url],
          ),
          bunkers: ndk.bunkers,
          cancelSignal: cancel.future,
        ),
        isCancelled,
      );
      await subscriptionOpened();
      cancel.complete();

      await login;
      expect(ndk.accounts.isLoggedIn, isFalse);
      await subscriptionsClosed();
    });

    test('cancelSignal leaves the signer alone once logged in', () async {
      relay.nip46Responses['ping'] = null;
      final cancel = Completer<void>();
      await ndk.accounts.loginWithBunkerUrl(
        bunkerUrl: bunkerUrl(),
        bunkers: ndk.bunkers,
        cancelSignal: cancel.future,
      );

      final signer =
          ndk.accounts.getLoggedAccount()!.signer as Nip46EventSigner;
      signer.ping().ignore();
      cancel.complete();
      await Future<void>.delayed(Duration.zero);

      expect(signer.pendingRequests, hasLength(1));
    });
  });
}
