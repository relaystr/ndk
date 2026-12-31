import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ndk/domain_layer/usecases/gossip/gossip_adapters.dart';
import 'package:ndk/domain_layer/usecases/gossip/gossip_relay_directory.dart';
import 'package:ndk/domain_layer/usecases/gossip/relay_associations.dart';
import 'package:ndk/domain_layer/usecases/gossip/relay_discovery.dart';
import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../../mocks/mock_relay.dart';

void main() {
  for (final (path, engine, usePipeline) in const [
    ('RELAY_SETS', NdkEngine.RELAY_SETS, false),
    ('JIT', NdkEngine.JIT, false),
    ('pipeline', NdkEngine.RELAY_SETS, true),
  ]) {
    group('discovery through $path', () {
      final bob = Bip340.generatePrivateKey();
      final stranger = Bip340.generatePrivateKey().publicKey;
      late MockRelay indexer;
      late MockRelay bootstrap;
      late MemCacheManager cache;
      late Ndk ndk;

      setUp(() async {
        indexer = MockRelay(name: 'indexer');
        bootstrap = MockRelay(name: 'bootstrap');
        await indexer.startServer(
          nip65s: {
            bob: Nip65(
              pubKey: bob.publicKey,
              relays: {
                'wss://inbox.test': ReadWriteMarker.readOnly,
                'wss://outbox.test': ReadWriteMarker.writeOnly,
              },
              createdAt: 1700000000,
            ),
          },
        );
        await bootstrap.startServer();
        cache = MemCacheManager();
        ndk = Ndk(
          NdkConfig(
            eventVerifier: Bip340EventVerifier(),
            cache: cache,
            engine: engine,
            useRequestPipeline: usePipeline,
            bootstrapRelays: [bootstrap.url],
          ),
        );
      });

      tearDown(() async {
        await ndk.destroy();
        await indexer.stopServer();
        await bootstrap.stopServer();
      });

      GossipRelayDirectory directory(
        List<String> discoveryRelays, {
        Duration timeout = const Duration(seconds: 3),
      }) {
        final store = EventStoreRelayLists(cache);
        return GossipRelayDirectory(
          store: store,
          discovery: RelayDiscovery(
            query: RequestsRelayListQuery(ndk.requests),
            store: store,
            discoveryRelays: discoveryRelays,
            timeout: timeout,
          ),
        );
      }

      test('one query to the indexer serves concurrent lookups', () async {
        final subject = directory([indexer.url]);
        final pubkeys = {bob.publicKey, stranger};
        final [inbox, outbox] = await Future.wait([
          subject.resolve(pubkeys, direction: .inbox),
          subject.resolve(pubkeys, direction: .outbox),
        ]);

        expect(inbox.byPubkey[bob.publicKey]!.declaredUrls, [
          'wss://inbox.test',
        ]);
        expect(outbox.byPubkey[bob.publicKey]!.declaredUrls, [
          'wss://outbox.test',
        ]);
        expect(inbox.byPubkey[stranger]!.status, RelayListStatus.absent);
        expect(indexer.totalRequestedSubscriptionCount, 1);
        expect(bootstrap.totalRequestedSubscriptionCount, 0);

        final stored = await cache.loadEvents(
          pubKeys: [bob.publicKey],
          kinds: [Nip65.kKind],
        );
        expect(await Bip340EventVerifier().verify(stored.single), isTrue);
      });

      test('a dead discovery relay proves nothing', () async {
        final dead = MockRelay(name: 'dead');
        await dead.startServer();
        await dead.stopServer();
        final result = await directory([indexer.url, dead.url])
            .resolve({bob.publicKey, stranger}, direction: .inbox);

        expect(result.byPubkey[bob.publicKey]!.status, RelayListStatus.found);
        expect(result.byPubkey[stranger]!.status, RelayListStatus.unknown);
      });

      test('cancelling closes the subscription at the deadline', () async {
        final received = <Object?>[];
        final server = await HttpServer.bind('localhost', 0);
        addTearDown(() => server.close(force: true));
        server.transform(WebSocketTransformer()).listen((socket) {
          socket.listen(
            (message) => received.add((jsonDecode('$message') as List).first),
          );
        });
        final leave = Completer<void>();
        final lookup = directory(
          ['ws://localhost:${server.port}'],
          timeout: const Duration(milliseconds: 500),
        ).resolve({bob.publicKey}, direction: .inbox, cancelled: leave.future);
        await _until(() => received.contains('REQ'));
        leave.complete();
        expect((await lookup).isComplete, isFalse);
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(received, isNot(contains('CLOSE')));
        await _until(() => received.contains('CLOSE'));
      });

      test('a silent relay is left at the deadline', () async {
        indexer.silenceRequests = true;
        final elapsed = Stopwatch()..start();
        final result = await directory([indexer.url])
            .resolve({bob.publicKey}, direction: .inbox);

        expect(result.isComplete, isFalse);
        expect(elapsed.elapsed, lessThan(const Duration(seconds: 5)));
      });
    });
  }
}

Future<void> _until(bool Function() condition) async {
  final elapsed = Stopwatch()..start();
  while (!condition()) {
    if (elapsed.elapsed > const Duration(seconds: 1)) {
      fail('condition not met in time');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
