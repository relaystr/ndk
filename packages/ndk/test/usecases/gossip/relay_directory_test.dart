import 'package:ndk/domain_layer/usecases/gossip/gossip_adapters.dart';
import 'package:ndk/domain_layer/usecases/gossip/gossip_relay_directory.dart';
import 'package:ndk/domain_layer/usecases/gossip/relay_associations.dart';
import 'package:ndk/domain_layer/usecases/gossip/relay_directory.dart';
import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart' show MemCacheManager;
import 'package:test/test.dart';

import 'gossip_fixtures.dart';

void main() {
  late MemCacheManager cache;

  setUp(() => cache = MemCacheManager());

  GossipRelayDirectory directory({
    Map<String, Map<String, ReadWriteMarker>> configured = const {},
    Set<String> blocked = const {},
    bool useContactLists = false,
    RelayListStore? store,
  }) => GossipRelayDirectory(
    store: store ?? EventStoreRelayLists(cache),
    configured: configured,
    isAllowed: (url) => !blocked.contains(url),
    useContactLists: useContactLists,
    maxDeclaredRelays: 3,
    maxInferredRelays: 2,
  );

  Future<PubkeyRelays> bobIn(
    GossipRelayDirectory directory,
    RelayDirection direction, {
    Iterable<RelayHint> hints = const [],
  }) async {
    final result = await directory.resolve(
      {bob},
      direction: direction,
      hints: hints,
    );
    return result.byPubkey[bob]!;
  }

  test('splits a list by direction, in the order it declares', () async {
    await cache.saveEvent(
      relayList(bob, [
        ['r', 'wss://Read.test/', 'read'],
        ['r', 'wss://write.test', 'write'],
        ['r', 'wss://both.test'],
      ]),
    );

    final inbox = await bobIn(directory(), RelayDirection.inbox);
    expect(inbox.status, RelayListStatus.found);
    expect(inbox.declared, const [
      RelayAssociation('wss://read.test', RelayEvidence.nip65),
      RelayAssociation('wss://both.test', RelayEvidence.nip65),
    ]);
    final outbox = await bobIn(directory(), RelayDirection.outbox);
    expect(outbox.declaredUrls, ['wss://write.test', 'wss://both.test']);
  });

  test('answers for every pubkey, and never looks up an invalid one', () async {
    final store = MemoryRelayLists([
      relayList(alice, [
        ['r', 'wss://a.test'],
      ]),
    ]);
    final result = await directory(store: store)
        .resolve({alice, bob, 'npub1x', 'A' * 64}, direction: .outbox);

    expect(result.byPubkey.keys, {alice, bob, 'npub1x', 'A' * 64});
    expect(result.unresolved, {bob, 'npub1x', 'A' * 64});
    expect(result.isComplete, isFalse);
    expect(store.loaded, [
      {alice, bob},
    ]);
  });

  test('a write-only list never turns into an inbox', () async {
    await cache.saveEvent(
      relayList(bob, [
        ['r', 'wss://write.test', 'write'],
      ]),
    );
    final inbox = await bobIn(
      directory(),
      RelayDirection.inbox,
      hints: [const RelayHint(pubkey: bob, relayUrl: 'wss://hint.test')],
    );

    expect(inbox.status, RelayListStatus.noneUsable);
    expect(inbox.declared, isEmpty);
    expect(inbox.inferred, isEmpty);
  });

  test('hints only suggest relays while there is no list', () async {
    final relays = await bobIn(
      directory(blocked: {'wss://blocked.test'}),
      RelayDirection.inbox,
      hints: const [
        RelayHint(pubkey: bob, relayUrl: 'wss://seen.test', isObserved: true),
        RelayHint(pubkey: alice, relayUrl: 'wss://alice.test'),
        RelayHint(pubkey: bob, relayUrl: 'wss://blocked.test'),
        RelayHint(pubkey: bob, relayUrl: 'not a relay'),
        RelayHint(pubkey: bob, relayUrl: 'wss://hint.test/'),
        RelayHint(pubkey: bob, relayUrl: 'wss://hint.test'),
        RelayHint(pubkey: bob, relayUrl: 'wss://extra.test', isObserved: true),
      ],
    );

    expect(relays.status, RelayListStatus.unknown);
    expect(relays.declared, isEmpty);
    expect(relays.inferred, const [
      RelayAssociation('wss://hint.test', RelayEvidence.hint),
      RelayAssociation('wss://seen.test', RelayEvidence.observed),
    ]);
  });

  test('configured relays replace the list, restrictions included', () async {
    final store = MemoryRelayLists([
      relayList(bob, [
        ['r', 'wss://declared.test'],
      ]),
    ]);
    final configured = directory(
      store: store,
      configured: {
        bob: {'wss://mine.test/': ReadWriteMarker.writeOnly},
      },
    );

    final outbox = await bobIn(configured, RelayDirection.outbox);
    expect(outbox.declared, const [
      RelayAssociation('wss://mine.test', RelayEvidence.configured),
    ]);
    final inbox = await bobIn(configured, RelayDirection.inbox);
    expect(inbox.status, RelayListStatus.noneUsable);
    expect(store.loaded, isEmpty);
  });

  test('kind 3 counts only when enabled and without a NIP-65 list', () async {
    await cache.saveEvent(
      contactList(bob, '{"wss://old.test":{"read":true,"write":false}}'),
    );

    expect(
      (await bobIn(directory(), RelayDirection.inbox)).status,
      RelayListStatus.unknown,
    );
    final legacy = directory(useContactLists: true);
    expect((await bobIn(legacy, RelayDirection.inbox)).declared, const [
      RelayAssociation('wss://old.test', RelayEvidence.contactList),
    ]);
    expect(
      (await bobIn(legacy, RelayDirection.outbox)).status,
      RelayListStatus.noneUsable,
    );

    await cache.saveEvent(relayList(bob, const [], createdAt: 1));
    expect(
      (await bobIn(legacy, RelayDirection.inbox)).status,
      RelayListStatus.noneUsable,
    );
  });

  test('of two lists of the same second, the lower id wins', () async {
    final events = [
      for (final name in ['x', 'y', 'z'])
        relayList(bob, [
          ['r', 'wss://$name.test'],
        ]),
    ];
    final winner = events.reduce((a, b) => a.id.compareTo(b.id) < 0 ? a : b);

    for (final order in [events, events.reversed.toList()]) {
      final relays = await bobIn(
        directory(store: MemoryRelayLists(order)),
        RelayDirection.inbox,
      );
      expect(relays.declaredUrls, [winner.tags.single[1]]);
    }
  });

  test('hostile lists are bounded and never throw', () async {
    await cache.saveEvents([
      relayList(bob, [
        [],
        ['r'],
        ['r', ''],
        ['r', 'http://web.test'],
        ['r', 'wss://${'a' * 600}.test'],
        ['r', 'wss://blocked.test'],
        for (var i = 0; i < 5000; i++) ['r', 'wss://r$i.test'],
      ]),
      contactList(alice, '["wss://not-a-map.test"]'),
    ]);
    final guarded = directory(
      blocked: {'wss://blocked.test'},
      useContactLists: true,
    );

    expect((await bobIn(guarded, RelayDirection.inbox)).declaredUrls, [
      'wss://r0.test',
      'wss://r1.test',
      'wss://r2.test',
    ]);
    final alices = await guarded.resolve({alice}, direction: .inbox);
    expect(alices.byPubkey[alice]!.status, RelayListStatus.unknown);
  });

  test('oversized kind-3 content is not parsed', () async {
    final padding = ' ' * (64 * 1024);
    await cache.saveEvent(
      contactList(bob, '{"wss://old.test":{"read":true}}$padding'),
    );
    final relays = await bobIn(
      directory(useContactLists: true),
      RelayDirection.inbox,
    );
    expect(relays.status, RelayListStatus.unknown);
  });

  test('cancelling ends a lookup stuck in the cache', () async {
    final result = await directory(
      store: MemoryRelayLists([])..hangs = true,
      configured: {
        alice: {'wss://mine.test': ReadWriteMarker.readWrite},
      },
    ).resolve({alice, bob}, direction: .inbox, cancelled: Future.value());
    expect(result.unresolved, {bob});
  });

  test('a broken cache leaves pubkeys unresolved', () async {
    final result = await directory(
      store: MemoryRelayLists(const [], failsToLoad: true),
    ).resolve({bob}, direction: .inbox);
    expect(result.unresolved, {bob});
  });
}
