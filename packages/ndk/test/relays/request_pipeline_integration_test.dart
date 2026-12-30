import 'dart:async';

import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../mocks/mock_event_verifier.dart';
import '../mocks/mock_relay.dart';
import '../mocks/mock_slow_signer.dart';

void main() {
  final keyPair = Bip340.generatePrivateKey();

  Nip01Event textNote(String content) => Nip01Event(
    kind: Nip01Event.kTextNodeKind,
    pubKey: keyPair.publicKey,
    content: content,
    tags: const [],
    createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
  );

  Future<void> waitForActiveSubscriptions(
    MockRelay relay,
    int expected, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (relay.activeSubscriptionCount != expected) {
      if (DateTime.now().isAfter(deadline)) {
        fail(
          'Timed out waiting for $expected active subscriptions, '
          'got ${relay.activeSubscriptionCount}',
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  late MockRelay relay;
  late Ndk ndk;

  setUp(() async {
    relay = MockRelay(name: 'pipeline relay');
    await relay.startServer(textNotes: {keyPair: textNote('pipeline note')});
    ndk = Ndk(
      NdkConfig(
        eventVerifier: MockEventVerifier(),
        cache: MemCacheManager(),
        engine: NdkEngine.RELAY_SETS,
        bootstrapRelays: [relay.url],
        useRequestPipeline: true,
      ),
    );
  });

  tearDown(() async {
    await ndk.destroy();
    await relay.stopServer();
  });

  test(
    'query uses the websocket coordinator and reports relay outcomes',
    () async {
      final response = ndk.requests.query(
        filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
        explicitRelays: [relay.url],
        cacheRead: false,
      );

      final events = await response.stream.toList();
      expect(events.map((e) => e.content), ['pipeline note']);
      // ignore: deprecated_member_use
      expect(events.first.sources, contains(relay.url));
      expect(
        response.relayOutcomes[relay.url]?.status,
        RelayRequestStatus.eose,
      );
    },
  );

  test('timeout closes the stream and cancels the REQ', () async {
    final slow = MockRelay(name: 'slow relay');
    await slow.startServer(
      textNotes: {keyPair: textNote('late note')},
      delayResponse: const Duration(milliseconds: 1500),
    );
    addTearDown(() => slow.stopServer());

    var timedOut = false;
    final response = ndk.requests.query(
      filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
      explicitRelays: [slow.url],
      cacheRead: false,
      timeout: const Duration(seconds: 1),
      timeoutCallback: () => timedOut = true,
    );

    final events = await response.stream.toList();
    expect(events, isEmpty);
    expect(timedOut, isTrue);

    await waitForActiveSubscriptions(slow, 1);
    await waitForActiveSubscriptions(slow, 0);
  });

  test('hintedRelays route a query when no explicit relay is given', () async {
    final bootstrap = MockRelay(name: 'unused bootstrap relay');
    final hinted = MockRelay(name: 'hinted relay');
    await bootstrap.startServer();
    await hinted.startServer(textNotes: {keyPair: textNote('hint note')});
    addTearDown(() async {
      await hinted.stopServer();
      await bootstrap.stopServer();
    });

    final response = ndk.requests.query(
      filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
      hintedRelays: [hinted.url],
      cacheRead: false,
    );

    final events = await response.stream.toList();
    expect(events.map((e) => e.content), ['hint note']);
    // ignore: deprecated_member_use
    expect(events.first.sources, contains(hinted.url));
    expect(bootstrap.totalRequestedSubscriptionCount, 0);
  });

  test('closeSubscription sends CLOSE for pipeline subscriptions', () async {
    final response = ndk.requests.subscription(
      filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
      explicitRelays: [relay.url],
      cacheRead: false,
    );

    final received = Completer<Nip01Event>();
    final subscription = response.stream.listen(received.complete);
    await received.future.timeout(const Duration(seconds: 3));
    await waitForActiveSubscriptions(relay, 1);

    await ndk.requests.closeSubscription(response.requestId);
    await subscription.cancel();
    await waitForActiveSubscriptions(relay, 0);
  });

  test('closeAllSubscription completes with requests still open', () async {
    final subscription = ndk.requests.subscription(
      filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
      explicitRelays: [relay.url],
      cacheRead: false,
    );
    await waitForActiveSubscriptions(relay, 1);

    await ndk.requests.closeAllSubscription().timeout(
      const Duration(seconds: 2),
    );
    await subscription.stream.drain<void>().timeout(const Duration(seconds: 2));
    await waitForActiveSubscriptions(relay, 0);
  });

  test('destroy completes while a relay has not answered a query', () async {
    relay.silenceRequests = true;
    final response = ndk.requests.query(
      filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
      explicitRelays: [relay.url],
      cacheRead: false,
    );
    while (relay.totalRequestedSubscriptionCount == 0) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    await ndk.destroy().timeout(const Duration(seconds: 2));
    expect(await response.future.timeout(const Duration(seconds: 2)), isEmpty);
  });

  test('destroy completes right after closing a subscription', () async {
    final response = ndk.requests.subscription(
      filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
      explicitRelays: [relay.url],
      cacheRead: false,
    );
    await waitForActiveSubscriptions(relay, 1);

    await ndk.requests.closeSubscription(response.requestId);
    await ndk.destroy().timeout(const Duration(seconds: 2));
  });

  test(
    'cancelling the user stream sends CLOSE for pipeline subscriptions',
    () async {
      final response = ndk.requests.subscription(
        filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
        explicitRelays: [relay.url],
        cacheRead: false,
      );

      final subscription = response.stream.listen((_) {});
      await waitForActiveSubscriptions(relay, 1);
      await subscription.cancel();
      await waitForActiveSubscriptions(relay, 0);
    },
  );

  test('a merged request reports the relays of the one serving it', () async {
    final filter = Filter(kinds: [Nip01Event.kTextNodeKind]);
    final first = ndk.requests.query(filter: filter);
    final merged = ndk.requests.query(filter: filter);
    final streamed = merged.relayOutcomesStream.toList();

    await Future.wait([first.future, merged.future]);

    final expected = {relay.url: RelayRequestOutcome(RelayRequestStatus.eose)};
    expect(merged.relayOutcomes, expected);
    expect(await merged.relayOutcomesDone, expected);
    expect((await streamed).last, expected);
    expect(relay.totalRequestedSubscriptionCount, 1);
  });

  group('the timeout stands still while', () {
    const timeout = Duration(seconds: 2);
    const answerDelay = Duration(seconds: 3);

    late MockRelay authRelay;

    setUp(() async {
      authRelay = MockRelay(name: 'auth relay', requireAuthForRequests: true);
      await authRelay.startServer(textNotes: {keyPair: textNote('private')});
    });

    tearDown(() => authRelay.stopServer());

    Future<List<Nip01Event>> queryWith({
      required AuthHandler authHandler,
      required EventSigner signer,
      required AuthPolicy Function(Account account) auth,
    }) async {
      final ndk = Ndk(
        NdkConfig(
          eventVerifier: MockEventVerifier(),
          cache: MemCacheManager(),
          bootstrapRelays: [authRelay.url],
          authHandler: authHandler,
          useRequestPipeline: true,
        ),
      );
      addTearDown(ndk.destroy);
      final account = Account(
        pubkey: keyPair.publicKey,
        type: AccountType.externalSigner,
        signer: signer,
      );
      return ndk.requests
          .query(
            filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
            timeout: timeout,
            auth: auth(account),
          )
          .future;
    }

    final signer = Bip340EventSigner(
      privateKey: keyPair.privateKey,
      publicKey: keyPair.publicKey,
    );
    AuthPolicy allowed(Account account) => AuthPolicy.allow(account);
    AuthPolicy required(Account account) => AuthPolicy.require(account);

    for (final auth in [allowed, required]) {
      final policy = auth == allowed ? 'allowed' : 'required';
      test('the handler decides on $policy auth', () async {
        final events = await queryWith(
          authHandler: (_, _) => Future.delayed(answerDelay, () => true),
          signer: signer,
          auth: auth,
        );
        expect(events.map((event) => event.content), ['private']);
      });
    }

    test('the signer signs', () async {
      final events = await queryWith(
        authHandler: (_, _) async => true,
        signer: MockSlowSigner(innerSigner: signer, delay: answerDelay),
        auth: allowed,
      );
      expect(events.map((event) => event.content), ['private']);
    });
  });
}
