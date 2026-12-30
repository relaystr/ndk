import 'dart:io';

import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:ndk_core/shared/nips/nip01/key_pair.dart';
import 'package:test/test.dart';

import '../../mocks/mock_relay.dart';

void main() {
  for (final useRequestPipeline in [false, true]) {
    group('inbox delivery [request pipeline: $useRequestPipeline]', () {
      final aliceKey = Bip340.generatePrivateKey();
      final bobKey = Bip340.generatePrivateKey();
      final carolKey = Bip340.generatePrivateKey();
      final daveKey = Bip340.generatePrivateKey();
      late MockRelay outbox;
      late MockRelay shared;
      late MockRelay bobsInbox;
      late MockRelay carolsInbox;
      late MockRelay indexer;
      late MockRelay bootstrap;
      late MemCacheManager cache;
      late Ndk ndk;

      Future<MockRelay> start(String name, {Map<KeyPair, Nip65>? lists}) async {
        final relay = MockRelay(
          name: name,
          rejectEventMessage: 'blocked: not here',
        );
        await relay.startServer(nip65s: lists);
        addTearDown(relay.stopServer);
        return relay;
      }

      Nip65 list(KeyPair key, Map<String, ReadWriteMarker> relays) =>
          Nip65(pubKey: key.publicKey, relays: relays, createdAt: 1700000000);

      Ndk ndkWith(
        Gossip gossip,
        MemCacheManager cache, {
        List<String> ignoreRelays = const [],
      }) => Ndk(
        NdkConfig(
          ignoreRelays: ignoreRelays,
          eventVerifier: Bip340EventVerifier(useIsolate: false),
          cache: cache,
          bootstrapRelays: [bootstrap.url],
          useBroadcastPipeline: true,
          useRequestPipeline: useRequestPipeline,
          broadcastRoutingPolicy: gossip.broadcastRouting,
        ),
      );

      setUp(() async {
        outbox = await start('outbox');
        shared = await start('shared');
        bobsInbox = await start('bobs inbox');
        carolsInbox = await start('carols inbox');
        bootstrap = await start('bootstrap');
        indexer = await start(
          'indexer',
          lists: {
            aliceKey: list(aliceKey, {
              outbox.url: ReadWriteMarker.writeOnly,
              shared.url: ReadWriteMarker.writeOnly,
            }),
            bobKey: list(bobKey, {
              shared.url: ReadWriteMarker.readOnly,
              bobsInbox.url: ReadWriteMarker.readOnly,
            }),
            carolKey: list(carolKey, {
              carolsInbox.url: ReadWriteMarker.readWrite,
            }),
            daveKey: list(daveKey, {
              carolsInbox.url: ReadWriteMarker.readOnly,
              bobsInbox.url: ReadWriteMarker.readOnly,
            }),
          },
        );
        cache = MemCacheManager();
        ndk = ndkWith(
          Gossip(allowLocalRelays: true, discoveryRelays: [indexer.url]),
          cache,
        );
        addTearDown(ndk.destroy);
        ndk.accounts.loginPrivateKey(
          pubkey: aliceKey.publicKey,
          privkey: aliceKey.privateKey!,
        );
      });

      Future<Nip01Event> noteBy(
        KeyPair author, {
        List<List<String>> tags = const [],
      }) =>
          Bip340EventSigner(
            privateKey: author.privateKey,
            publicKey: author.publicKey,
          ).sign(
            Nip01Event(
              pubKey: author.publicKey,
              kind: 1,
              tags: tags,
              content: 'note of ${author.publicKey}',
            ),
          );

      Map<String, int> copies() => {
        for (final relay in [
          outbox,
          shared,
          bobsInbox,
          carolsInbox,
          indexer,
          bootstrap,
        ])
          if (relay.receivedEvents.isNotEmpty)
            relay.name: relay.receivedEvents.length,
      };

      test('a reply reaches outboxes and inboxes from a cold cache', () async {
        final root = await noteBy(bobKey);
        final parent = await noteBy(
          carolKey,
          tags: [
            ['e', root.id, '', 'root', bobKey.publicKey],
          ],
        );

        final result = await ndk.broadcast
            .broadcastReply(event: parent, content: 'hi')
            .broadcastDoneFuture;

        expect(copies(), {
          'outbox': 1,
          'shared': 1,
          'bobs inbox': 1,
          'carols inbox': 1,
        });
        expect(
          result.map((response) => response.relayUrl),
          unorderedEquals([
            outbox.url,
            shared.url,
            bobsInbox.url,
            carolsInbox.url,
          ]),
        );
        expect(result.every((r) => r.broadcastSuccessful), isTrue);
        final reply = bobsInbox.receivedEvents.single;
        expect(
          await Bip340EventVerifier(useIsolate: false).verify(reply),
          isTrue,
        );
      });

      test('a reaction reaches its target only', () async {
        final target = await noteBy(
          carolKey,
          tags: [
            ['p', bobKey.publicKey],
          ],
        );
        await ndk.broadcast
            .broadcastReaction(event: target)
            .broadcastDoneFuture;
        expect(copies(), {'outbox': 1, 'shared': 1, 'carols inbox': 1});
      });

      test('a signed reply that only names an event keeps its bytes', () async {
        final parent = await noteBy(carolKey);
        await cache.saveEvent(parent);
        final reply = await noteBy(
          aliceKey,
          tags: [
            ['e', parent.id],
          ],
        );
        await ndk.broadcast.broadcast(nostrEvent: reply).broadcastDoneFuture;

        final received = carolsInbox.receivedEvents.single;
        expect((received.id, received.sig), (reply.id, reply.sig));
      });

      test('a deletion follows what it deletes', () async {
        final note = await noteBy(
          aliceKey,
          tags: [
            ['p', carolKey.publicKey],
          ],
        );
        await cache.saveEvent(note);
        await ndk.broadcast.broadcastDeletion(event: note).broadcastDoneFuture;
        expect(copies(), {'outbox': 1, 'shared': 1, 'carols inbox': 1});
      });

      test('named relays skip gossip, an empty list sends nothing', () async {
        final target = await noteBy(carolKey);
        await ndk.broadcast
            .broadcastReply(
              event: target,
              content: 'a',
              customRelays: [bootstrap.url],
            )
            .broadcastDoneFuture;
        final none = await ndk.broadcast
            .broadcastReply(event: target, content: 'b', customRelays: const [])
            .broadcastDoneFuture;

        expect(copies(), {'bootstrap': 1});
        expect(none, isEmpty);
        expect(indexer.requestedFilters, isEmpty);
      });

      test('the response tells whom the event reached', () async {
        carolsInbox.rejectFirstEventPublishes = 1;
        final stranger = Bip340.generatePrivateKey().publicKey;
        final note = await noteBy(
          aliceKey,
          tags: [
            ['p', bobKey.publicKey],
            ['p', carolKey.publicKey],
            ['p', stranger],
          ],
        );
        final response = ndk.broadcast.broadcast(nostrEvent: note);
        final delivery = await response.deliveryDone;

        expect(delivery?.origin, BroadcastPlanOrigin.gossip);
        expect(delivery?.publication.accepted, 2);
        expect(
          delivery?.recipients.map(
            (pubkey, coverage) => MapEntry(pubkey, coverage.accepted),
          ),
          {bobKey.publicKey: 2, carolKey.publicKey: 0, stranger: 0},
        );
        expect(delivery?.unresolvedRecipients, {stranger});
      });

      test('a named relay reports through pending delivery too', () async {
        final response = ndk.broadcast.broadcast(
          nostrEvent: await noteBy(aliceKey),
          specificRelays: [bootstrap.url],
        );
        expect((await response.deliveryDone)?.publication.accepted, 1);
      });

      test('a contact list goes to the outboxes only', () async {
        await ndk.broadcast
            .broadcast(
              nostrEvent: Nip01Event(
                pubKey: aliceKey.publicKey,
                kind: 3,
                tags: [
                  ['p', bobKey.publicKey],
                  ['p', carolKey.publicKey],
                ],
                content: '',
              ),
            )
            .broadcastDoneFuture;
        expect(copies(), {'outbox': 1, 'shared': 1});
      });

      test('blocked and ignored relays receive nothing', () async {
        final other = ndkWith(
          Gossip(allowLocalRelays: true, discoveryRelays: [indexer.url]),
          MemCacheManager(),
          ignoreRelays: [shared.url],
        );
        addTearDown(other.destroy);
        other.relays.globalState.blockedRelays.add(carolsInbox.url);
        final note = await noteBy(
          aliceKey,
          tags: [
            ['p', bobKey.publicKey],
            ['p', carolKey.publicKey],
          ],
        );
        final result = await other.broadcast
            .broadcast(nostrEvent: note)
            .broadcastDoneFuture;
        expect(copies(), {'outbox': 1, 'bobs inbox': 1});
        expect(result, hasLength(2));
      });

      test('a refused event goes to the next inbox', () async {
        carolsInbox.rejectFirstEventPublishes = 1;
        final other = ndkWith(
          Gossip(
            allowLocalRelays: true,
            discoveryRelays: [indexer.url],
            maxInboxRelays: 1,
          ),
          MemCacheManager(),
        );
        addTearDown(other.destroy);
        final note = await noteBy(
          aliceKey,
          tags: [
            ['p', daveKey.publicKey],
          ],
        );
        final result = await other.broadcast
            .broadcast(nostrEvent: note)
            .broadcastDoneFuture;
        expect(
          {for (final r in result) r.relayUrl: r.broadcastSuccessful},
          {
            outbox.url: true,
            shared.url: true,
            carolsInbox.url: false,
            bobsInbox.url: true,
          },
        );
      });

      test('a silent indexer does not keep a note from the fallback', () async {
        final silent = await HttpServer.bind('localhost', 0);
        addTearDown(() => silent.close(force: true));
        silent.transform(WebSocketTransformer()).listen((_) {});
        final other = ndkWith(
          Gossip(
            allowLocalRelays: true,
            discoveryRelays: ['ws://localhost:${silent.port}'],
            lookupTimeout: const Duration(milliseconds: 500),
          ),
          MemCacheManager(),
        );
        addTearDown(other.destroy);
        final note = await noteBy(
          aliceKey,
          tags: [
            ['p', bobKey.publicKey],
          ],
        );

        final result = await other.broadcast
            .broadcast(nostrEvent: note)
            .broadcastDoneFuture;
        expect(result.map((r) => r.relayUrl), [bootstrap.url]);
        expect(copies(), {'bootstrap': 1});
      });

      test('one gossip serves one Ndk at a time', () async {
        final gossip = Gossip(
          allowLocalRelays: true,
          discoveryRelays: [indexer.url],
        );
        final first = ndkWith(gossip, MemCacheManager());
        expect(() => ndkWith(gossip, MemCacheManager()), throwsStateError);
        await first.destroy();
        final second = ndkWith(gossip, MemCacheManager());
        await second.destroy();
      });
    });
  }
}
