import 'dart:async';

import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:ndk_core/shared/nips/nip01/key_pair.dart';
import 'package:test/test.dart';

import '../../mocks/mock_relay.dart';

void main() {
  final bobKey = Bip340.generatePrivateKey();
  final carolKey = Bip340.generatePrivateKey();
  late MockRelay bobsOutbox;
  late MockRelay bobsSpare;
  late MockRelay bobsInbox;
  late MockRelay carolsOutbox;
  late MockRelay indexer;
  late MockRelay bootstrap;

  Nip01Event note(
    KeyPair author,
    String content, {
    List<List<String>> tags = const [],
  }) => Nip01Utils.signWithPrivateKey(
    event: Nip01Event(
      pubKey: author.publicKey,
      kind: 1,
      tags: tags,
      content: content,
    ),
    privateKey: author.privateKey!,
  );

  Future<MockRelay> start(
    String name, {
    Map<KeyPair, Nip01Event>? notes,
    Map<KeyPair, Nip65>? lists,
  }) async {
    final relay = MockRelay(name: name);
    await relay.startServer(textNotes: notes, nip65s: lists);
    addTearDown(relay.stopServer);
    return relay;
  }

  Nip65 list(KeyPair key, Map<String, ReadWriteMarker> relays) =>
      Nip65(pubKey: key.publicKey, relays: relays, createdAt: 1700000000);

  Ndk ndkWith(RequestRoutingPolicy? policy, {CacheManager? cache}) {
    final ndk = Ndk(
      NdkConfig(
        eventVerifier: Bip340EventVerifier(useIsolate: false),
        cache: cache ?? MemCacheManager(),
        bootstrapRelays: [bootstrap.url],
        useRequestPipeline: true,
        requestRoutingPolicy: policy,
      ),
    );
    addTearDown(ndk.destroy);
    return ndk;
  }

  setUp(() async {
    final bobsNote = note(bobKey, 'from bob');
    bobsOutbox = await start('bobs outbox', notes: {bobKey: bobsNote});
    bobsSpare = await start('bobs spare', notes: {bobKey: bobsNote});
    bobsInbox = await start(
      'bobs inbox',
      notes: {
        carolKey: note(
          carolKey,
          'to bob',
          tags: [
            ['p', bobKey.publicKey],
          ],
        ),
      },
    );
    carolsOutbox = await start(
      'carols outbox',
      notes: {carolKey: note(carolKey, 'from carol')},
    );
    bootstrap = await start('bootstrap');
    indexer = await start(
      'indexer',
      lists: {
        bobKey: list(bobKey, {
          bobsOutbox.url: ReadWriteMarker.writeOnly,
          bobsSpare.url: ReadWriteMarker.writeOnly,
          bobsInbox.url: ReadWriteMarker.readOnly,
        }),
        carolKey: list(carolKey, {carolsOutbox.url: ReadWriteMarker.writeOnly}),
      },
    );
  });

  final feed = Filter(
    authors: [bobKey.publicKey, carolKey.publicKey],
    kinds: [1],
  );

  test('a destroyed Ndk looks for no more relay lists', () async {
    final silent = MockRelay(name: 'silent');
    await silent.startServer(delayResponse: const Duration(seconds: 1));
    addTearDown(silent.stopServer);
    final gossip = Gossip(
      allowLocalRelays: true,
      discoveryRelays: [silent.url],
    );
    final ndk = ndkWith(gossip.requestRouting);
    final response = ndk.requests.query(
      filter: Filter(
        authors: [
          for (var i = 1; i <= 1000; i++) i.toRadixString(16).padLeft(64, '0'),
        ],
        kinds: [1],
      ),
    );
    while (silent.receivedRequestIds.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final asked = silent.receivedRequestIds.length;

    await ndk.destroy();
    await response.future;
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(silent.receivedRequestIds, hasLength(asked));
    expect(silent.connectedClientCount, 0);
  });

  for (final (name, strategy) in <(String, GossipStrategy Function())>[
    ('dynamic', DynamicStrategy.new),
    ('precomputed', PrecomputedStrategy.new),
  ]) {
    group('[$name]', () {
      Gossip gossip() => Gossip(
        allowLocalRelays: true,
        discoveryRelays: [indexer.url],
        strategy: strategy(),
      );

      test('a feed is read from outboxes nobody shares', () async {
        final ndk = ndkWith(gossip().requestRouting);
        final notes = await ndk.requests.query(filter: feed).future;

        expect(
          notes.map((event) => event.content),
          unorderedEquals(['from bob', 'from carol']),
        );
        expect(bootstrap.requestedFilters, isEmpty);
        expect(bobsInbox.requestedFilters, isEmpty);
        expect(carolsOutbox.requestedFilters.map((f) => f.single.authors), [
          [carolKey.publicKey],
        ]);
      });

      test('mentions are read from inboxes', () async {
        final ndk = ndkWith(gossip().requestRouting);
        final notes = await ndk.requests
            .query(
              filter: Filter(pTags: [bobKey.publicKey], kinds: [1]),
            )
            .future;
        expect(notes.map((event) => event.content), ['to bob']);
        expect(bobsOutbox.requestedFilters, isEmpty);
      });

      test('another outbox takes over for a dead one', () async {
        final ndk = ndkWith(gossip().requestRouting);
        final (first, second) = bobsOutbox.url.compareTo(bobsSpare.url) < 0
            ? (bobsOutbox, bobsSpare)
            : (bobsSpare, bobsOutbox);
        await first.stopServer();
        final notes = await ndk.requests
            .query(
              filter: Filter(authors: [bobKey.publicKey], kinds: [1]),
              desiredCoverage: 1,
            )
            .future;
        expect(notes.map((event) => event.content), ['from bob']);
        expect(second.requestedFilters, hasLength(1));
      });

      test('after a restart nothing is waited for', () async {
        final cache = MemCacheManager();
        final before = ndkWith(gossip().requestRouting, cache: cache);
        await before.requests.query(filter: feed).future;
        await before.destroy();

        final silent = MockRelay(name: 'silent indexer', ignoreRequests: true);
        await silent.startServer();
        addTearDown(silent.stopServer);
        final after = ndkWith(
          Gossip(
            allowLocalRelays: true,
            discoveryRelays: [silent.url],
            strategy: strategy(),
          ).requestRouting,
          cache: cache,
        );
        final clock = Stopwatch()..start();
        final notes = await after.requests
            .query(filter: feed, cacheRead: false)
            .future;
        expect(clock.elapsed, lessThan(const Duration(seconds: 2)));
        expect(
          notes.map((event) => event.content),
          unorderedEquals(['from bob', 'from carol']),
        );
      });
    });
  }

  test('saved picks also cover users without a relay list', () async {
    final cache = MemCacheManager();
    final dave = Bip340.generatePrivateKey().publicKey;
    final withDave = Filter(authors: [bobKey.publicKey, dave], kinds: [1]);
    RequestRoutingPolicy routing(MockRelay discovery) => Gossip(
      allowLocalRelays: true,
      discoveryRelays: [discovery.url],
      strategy: PrecomputedStrategy(),
    ).requestRouting;
    final before = ndkWith(routing(indexer), cache: cache);
    await before.requests.query(filter: withDave).future;
    await before.destroy();

    final silent = MockRelay(name: 'silent indexer', ignoreRequests: true);
    await silent.startServer();
    addTearDown(silent.stopServer);
    bootstrap.requestedFilters.clear();
    final after = ndkWith(routing(silent), cache: cache);
    final clock = Stopwatch()..start();
    final notes = await after.requests
        .query(filter: withDave, cacheRead: false)
        .future;
    expect(clock.elapsed, lessThan(const Duration(seconds: 2)));
    expect(notes.map((event) => event.content), ['from bob']);
    expect(bootstrap.requestedFilters.map((f) => f.single.authors), [
      [dave],
    ]);
  });

  test('concurrent requests share one lookup', () async {
    final ndk = ndkWith(
      Gossip(
        allowLocalRelays: true,
        discoveryRelays: [indexer.url],
      ).requestRouting,
    );
    final results = await Future.wait([
      for (final kind in [1, 6, 7])
        ndk.requests
            .query(
              filter: Filter(authors: [bobKey.publicKey], kinds: [kind]),
            )
            .future,
    ]);
    expect(results.first, hasLength(1));
    expect(indexer.requestedFilters, hasLength(1));
  });

  test('without the request policy nothing is looked up', () async {
    final gossip = Gossip(
      allowLocalRelays: true,
      discoveryRelays: [indexer.url],
    );
    final ndk = Ndk(
      NdkConfig(
        eventVerifier: Bip340EventVerifier(useIsolate: false),
        cache: MemCacheManager(),
        bootstrapRelays: [bootstrap.url],
        useRequestPipeline: true,
        useBroadcastPipeline: true,
        broadcastRoutingPolicy: gossip.broadcastRouting,
      ),
    );
    addTearDown(ndk.destroy);
    expect(await ndk.requests.query(filter: feed).future, isEmpty);
    expect(bootstrap.requestedFilters, hasLength(1));
    expect(indexer.requestedFilters, isEmpty);

    final routed = await ndk.requests
        .query(
          filter: feed,
          cacheRead: false,
          routingPolicy: gossip.precomputed(
            RelaySet(
              name: 'feed',
              pubKey: bobKey.publicKey,
              direction: RelayDirection.outbox,
              relaysMap: {
                bobsSpare.url: [
                  PubkeyMapping(
                    pubKey: bobKey.publicKey,
                    rwMarker: ReadWriteMarker.writeOnly,
                  ),
                ],
              },
            ),
          ),
        )
        .future;
    expect(
      routed.map((event) => event.content),
      unorderedEquals(['from bob', 'from carol']),
    );
    expect(bobsSpare.requestedFilters, hasLength(1));
    expect(bobsOutbox.requestedFilters, isEmpty);
    expect(indexer.requestedFilters, hasLength(1));
  });

  test('a subscription outlives one of its relays', () async {
    final ndk = ndkWith(
      Gossip(
        allowLocalRelays: true,
        discoveryRelays: [indexer.url],
      ).requestRouting,
    );
    final subscription = ndk.requests.subscription(
      filter: feed,
      desiredCoverage: 1,
    );
    final received = <String>[];
    final both = Completer<void>();
    final listener = subscription.stream.listen((event) {
      received.add(event.content);
      if (received.length == 2) both.complete();
    });
    addTearDown(listener.cancel);
    await both.future.timeout(const Duration(seconds: 5));

    await carolsOutbox.stopServer();
    final late = Completer<void>();
    subscription.stream.listen((event) {
      if (event.content == 'later' && !late.isCompleted) late.complete();
    });
    final publisher = ndkWith(null);
    publisher.accounts.loginPrivateKey(
      pubkey: bobKey.publicKey,
      privkey: bobKey.privateKey!,
    );
    await publisher.broadcast
        .broadcast(
          nostrEvent: note(bobKey, 'later'),
          specificRelays: [bobsOutbox.url, bobsSpare.url],
        )
        .broadcastDoneFuture;
    await late.future.timeout(const Duration(seconds: 5));
    await ndk.requests.closeSubscription(subscription.requestId);
  });
}
