import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../mocks/mock_event_verifier.dart';
import '../mocks/mock_relay.dart';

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
      delayResponse: const Duration(milliseconds: 300),
    );
    addTearDown(() => slow.stopServer());

    var timedOut = false;
    final response = ndk.requests.query(
      filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
      explicitRelays: [slow.url],
      cacheRead: false,
      timeout: const Duration(milliseconds: 100),
      timeoutCallback: () => timedOut = true,
    );

    final events = await response.stream.toList();
    expect(events, isEmpty);
    expect(timedOut, isTrue);

    await waitForActiveSubscriptions(slow, 1);
    await waitForActiveSubscriptions(slow, 0);
  });

  test('a query completes when two relays fail one after the other', () async {
    Future<String> startRefusingRelay(Duration delay) async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        final socket = await WebSocketTransformer.upgrade(request);
        socket.listen((message) async {
          final frame = jsonDecode(message as String) as List;
          if (frame.first != 'REQ') return;
          await Future<void>.delayed(delay);
          socket.add(jsonEncode(['CLOSED', frame[1], 'error: refused']));
        });
      });
      return 'ws://127.0.0.1:${server.port}';
    }

    final first = await startRefusingRelay(const Duration(milliseconds: 50));
    final second = await startRefusingRelay(const Duration(milliseconds: 250));

    var timedOut = false;
    final response = ndk.requests.query(
      filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
      explicitRelays: [relay.url, first, second],
      cacheRead: false,
      timeout: const Duration(seconds: 3),
      timeoutCallback: () => timedOut = true,
    );

    final events = await response.stream.toList();
    expect(events.map((e) => e.content), ['pipeline note']);
    expect(timedOut, isFalse);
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
}
