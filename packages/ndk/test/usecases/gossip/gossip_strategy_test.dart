import 'dart:async';

import 'package:ndk/data_layer/repositories/cache_manager/mem_cache_manager.dart';
import 'package:ndk/domain_layer/repositories/stores/relay_set_store.dart';
import 'package:ndk/domain_layer/usecases/gossip/gossip_strategy.dart';
import 'package:ndk/domain_layer/usecases/gossip/relay_associations.dart';
import 'package:ndk/domain_layer/usecases/gossip/relay_directory.dart';
import 'package:ndk/entities.dart';
import 'package:ndk_core/domain_layer/entities/relay_health.dart';
import 'package:test/test.dart';

import 'gossip_fixtures.dart';

const _a = 'wss://a.test';
const _b = 'wss://b.test';
const _c = 'wss://c.test';

final _never = Completer<void>().future;

Nip01Event _writes(String pubkey, List<String> relays) => relayList(pubkey, [
  for (final relay in relays) ['r', relay, 'write'],
]);

ReadDemand _demand(
  Set<String> pubkeys, {
  RelayDirection direction = RelayDirection.outbox,
  int coverage = 1,
  int maxRelays = 50,
  Set<String> without = const {},
  String? failedRelay,
}) => ReadDemand(
  pubkeys: pubkeys,
  direction: direction,
  coverage: coverage,
  maxRelays: maxRelays,
  accepts: (_, url) => !without.contains(url),
  failedRelay: failedRelay,
  ended: _never,
);

void main() {
  MemoryGossip network({Set<String> refused = const {}}) => MemoryGossip(
    lists: [
      _writes(alice, [_a, _b]),
      _writes(bob, [_b, _c]),
    ],
    refused: refused,
    discoveryRelays: const [],
  );

  for (final (name, create) in <(String, GossipStrategy Function())>[
    ('dynamic', DynamicStrategy.new),
    ('precomputed', PrecomputedStrategy.new),
  ]) {
    group('$name strategy', () {
      test('covers users with few relays and names those it cannot', () async {
        final cover = await create().assign(
          network(),
          _demand({alice, bob, carol}),
        );
        expect(cover.assignments, {
          _b: {alice, bob},
        });
        expect(cover.missing, {carol: 1});
      });

      test(
        'uses the outboxes or the inboxes, never one for the other',
        () async {
          final cover = await create().assign(
            network(),
            _demand({alice}, direction: RelayDirection.inbox),
          );
          expect(cover.assignments, isEmpty);
        },
      );

      test('keeps to the relays that may be used', () async {
        final strategy = create();
        final refusing = network(refused: {_b});
        expect(
          (await strategy.assign(refusing, _demand({alice, bob}))).assignments,
          {
            _a: {alice},
            _c: {bob},
          },
        );
        expect(
          (await strategy.assign(
            network(),
            _demand({alice}, without: {_a, _b}),
          )).assignments,
          isEmpty,
        );
        expect(
          (await create().assign(
            network(),
            _demand({alice, bob}, coverage: 2, maxRelays: 2),
          )).assignments,
          hasLength(2),
        );
      });
    });
  }

  test('the dynamic strategy follows how relays are doing', () async {
    final context = network();
    const strategy = DynamicStrategy();
    context.relayHealth = {
      _a: const RelayHealth(successes: 0, failures: 5, isConnected: false),
    };
    expect(
      (await strategy.assign(context, _demand({alice}))).assignments.keys,
      [_b],
    );
    context.relayHealth = {
      _b: const RelayHealth(successes: 0, failures: 5, isConnected: false),
    };
    expect(
      (await strategy.assign(context, _demand({alice}))).assignments.keys,
      [_a],
    );
  });

  group('the precomputed strategy', () {
    Future<List<String>> pick(
      PrecomputedStrategy strategy,
      MemoryGossip context, {
      Set<String> pubkeys = const {alice},
      int coverage = 1,
      Set<String> without = const {},
      String? failedRelay,
    }) async => (await strategy.assign(
      context,
      _demand(
        pubkeys,
        coverage: coverage,
        without: without,
        failedRelay: failedRelay,
      ),
    )).assignments.keys.toList();

    test('keeps to its pick without another lookup', () async {
      final context = network();
      final strategy = PrecomputedStrategy();
      final first = await pick(strategy, context);
      final lookups = context.lists.loaded.length;
      context.relayHealth = {
        first.single: const RelayHealth(
          successes: 0,
          failures: 5,
          isConnected: false,
        ),
      };
      expect(await pick(strategy, context), first);
      expect(context.lists.loaded, hasLength(lookups));
    });

    test('picks anew once a pick is old, too thin or refused', () async {
      final context = network();
      final old = PrecomputedStrategy(maxAge: Duration.zero);
      expect(await pick(old, context), [_a]);
      context.relayHealth = {
        _a: const RelayHealth(successes: 0, failures: 5, isConnected: false),
      };
      expect(await pick(old, context), [_b]);

      final strategy = PrecomputedStrategy();
      final other = network();
      expect(await pick(strategy, other), [_a]);
      expect(await pick(strategy, other, coverage: 2), [_a, _b]);
      expect(await pick(strategy, network(refused: {_a})), [_b]);
    });

    test('a pick the limit cut short is made anew', () async {
      const d = 'wss://d.test';
      final context = MemoryGossip(
        lists: [
          _writes(alice, [_a, _b]),
          _writes(bob, [_c, d]),
        ],
      );
      final strategy = PrecomputedStrategy();
      final limited = await strategy.assign(
        context,
        _demand({alice, bob}, coverage: 2, maxRelays: 3),
      );
      expect(limited.assignments, hasLength(3));
      expect(
        (await strategy.assign(
          context,
          _demand({bob}, coverage: 2),
        )).assignments.keys,
        unorderedEquals([_c, d]),
      );
    });

    test('a replacement stays in place of the relay that failed', () async {
      final context = network();
      final strategy = PrecomputedStrategy();
      expect(await pick(strategy, context), [_a]);
      expect(await pick(strategy, context, without: {_a}, failedRelay: _a), [
        _b,
      ]);
      expect(await pick(strategy, context), [_b]);
    });

    test('without a replacement the pick is kept', () async {
      final context = network();
      final strategy = PrecomputedStrategy();
      await pick(strategy, context);
      expect(
        await pick(strategy, context, without: {_a, _b}, failedRelay: _a),
        isEmpty,
      );
      expect(await pick(strategy, context), [_a]);
    });

    test('starts with a relay set and looks up whom it leaves out', () async {
      final context = network();
      final strategy = PrecomputedStrategy.from(
        RelaySet(
          name: 'feed',
          pubKey: alice,
          direction: RelayDirection.outbox,
          relaysMap: {
            'wss://set.test/': [
              PubkeyMapping(pubKey: alice, rwMarker: ReadWriteMarker.readWrite),
            ],
            'junk': [
              PubkeyMapping(pubKey: bob, rwMarker: ReadWriteMarker.readWrite),
            ],
          },
        ),
      );
      final cover = await strategy.assign(context, _demand({alice, bob}));
      expect(cover.assignments, {
        'wss://set.test': {alice},
        _b: {bob},
      });
    });

    test('forgets the oldest picks', () async {
      final context = network();
      final strategy = PrecomputedStrategy(maxEntries: 1);
      await pick(strategy, context, pubkeys: {alice});
      await pick(strategy, context, pubkeys: {bob});
      final lookups = context.lists.loaded.length;
      await pick(strategy, context, pubkeys: {bob});
      expect(context.lists.loaded, hasLength(lookups));
      await pick(strategy, context, pubkeys: {alice});
      expect(context.lists.loaded, hasLength(lookups + 1));
    });
  });

  group('outdated relay lists', () {
    late _LaggingDirectory directory;
    late MemoryGossip context;

    setUp(() {
      directory = _LaggingDirectory({
        alice: [_a],
        bob: [_b],
      });
      context = MemoryGossip()..directory = directory;
    });

    Future<Map<String, Set<String>>> relaysFor(GossipStrategy strategy) async =>
        (await strategy.assign(context, _demand({alice, bob}))).assignments;

    test('are used until the newer ones are found', () async {
      final strategy = PrecomputedStrategy();
      final outdated = {
        _a: {alice},
        _b: {bob},
      };
      expect(await relaysFor(strategy), outdated);
      expect(await relaysFor(strategy), outdated);
      expect(directory.running, 1);

      directory.answer({
        alice: [_c],
        bob: [_c],
      });
      await pumpEventQueue();
      final lookups = directory.lookups;
      expect(await relaysFor(strategy), {
        _c: {alice, bob},
      });
      expect(directory.lookups, lookups);
    });

    test('stay in use when no newer ones are found', () async {
      final strategy = PrecomputedStrategy();
      final outdated = await relaysFor(strategy);
      directory.answer(null);
      await pumpEventQueue();
      expect(await relaysFor(strategy), outdated);
    });

    test('are not what is saved', () async {
      final store = MemCacheManager();
      context.relaySets = store;
      final strategy = PrecomputedStrategy();
      await relaysFor(strategy);
      await pumpEventQueue();
      expect(store.relaySets, isEmpty);

      directory.answer({
        alice: [_c],
        bob: [_c],
      });
      await pumpEventQueue();
      expect(store.relaySets.values.single.relaysMap.keys, [_c]);
    });
  });

  group('saved picks', () {
    late MemCacheManager store;

    setUp(() => store = MemCacheManager());

    /// The next run of the application, with [directory] as what it finds.
    MemoryGossip restarted(RelayDirectory directory) => MemoryGossip()
      ..directory = directory
      ..relaySets = store;

    Future<void> pickAndSave({
      Map<String, List<String>> lists = const {
        alice: [_a, _b],
        bob: [_b],
        carol: [],
      },
    }) async {
      await PrecomputedStrategy().assign(
        restarted(_CurrentDirectory(lists)),
        _demand(lists.keys.toSet(), coverage: 2),
      );
      await pumpEventQueue();
    }

    RelaySet saved() => store.relaySets.values.single;

    void makeOld(Duration age) => saved().createdAt =
        DateTime.now().subtract(age).millisecondsSinceEpoch ~/ 1000;

    test('are used after a restart without a lookup', () async {
      await pickAndSave();
      final directory = _CurrentDirectory({});
      final cover = await PrecomputedStrategy().assign(
        restarted(directory),
        _demand({alice, bob, carol}, coverage: 2),
      );
      expect(cover.assignments, {
        _b: {alice, bob},
        _a: {alice},
      });
      expect(directory.lookups, 0);
    });

    test('are loaded once and saved only when they change', () async {
      final counting = _CountingStore(store);
      final context = restarted(
        _CurrentDirectory({
          alice: [_a],
        }),
      )..relaySets = counting;
      final strategy = PrecomputedStrategy();
      await Future.wait([
        for (var i = 0; i < 3; i++) strategy.assign(context, _demand({alice})),
      ]);
      await strategy.assign(context, _demand({alice}));
      await pumpEventQueue();
      expect((counting.loads, counting.saves), (1, 1));
    });

    test('are made anew when they are too old', () async {
      await pickAndSave();
      makeOld(const Duration(days: 2));
      final directory = _CurrentDirectory({
        alice: [_c],
      });
      final cover = await PrecomputedStrategy().assign(
        restarted(directory),
        _demand({alice}),
      );
      expect(cover.assignments.keys, [_c]);
    });

    test('without a date are not used', () async {
      await pickAndSave();
      saved().createdAt = null;
      final directory = _CurrentDirectory({});
      await PrecomputedStrategy().assign(
        restarted(directory),
        _demand({alice}),
      );
      expect(directory.lookups, 1);
    });

    test('do not get younger by saving them again', () async {
      await pickAndSave();
      makeOld(const Duration(hours: 20));
      final date = saved().createdAt;
      await PrecomputedStrategy().assign(
        restarted(
          _CurrentDirectory({
            key(7): [_c],
          }),
        ),
        _demand({key(7)}),
      );
      await pumpEventQueue();
      expect(saved().createdAt, date);
      expect(saved().relaysMap.keys, containsAll([_a, _b, _c]));
    });

    test('of users without a list are checked in the background', () async {
      await pickAndSave();
      makeOld(const Duration(days: 30));
      final directory = _LaggingDirectory({});
      final context = restarted(directory);
      final strategy = PrecomputedStrategy();
      final cover = await strategy.assign(context, _demand({carol}));
      expect(cover.assignments, isEmpty);
      expect(directory.running, 1);

      directory.answer({
        carol: [_c],
      });
      await pumpEventQueue();
      expect(
        (await strategy.assign(context, _demand({carol}))).assignments.keys,
        [_c],
      );
    });

    test('remember for how many relays each user was picked', () async {
      final lists = {
        alice: [_a, _b],
        bob: [_b, _c],
      };
      final strategy = PrecomputedStrategy();
      final context = MemoryGossip()..directory = _CurrentDirectory(lists);
      await strategy.assign(context, _demand({alice}));
      context.relaySets = store;
      await strategy.assign(context, _demand({bob}, coverage: 2));
      await pumpEventQueue();

      final directory = _CurrentDirectory(lists);
      final next = PrecomputedStrategy();
      final after = restarted(directory);
      await next.assign(after, _demand({alice}));
      await next.assign(after, _demand({bob}, coverage: 2));
      expect(directory.lookups, 0);
      await next.assign(after, _demand({alice}, coverage: 2));
      expect(directory.lookups, 1);
    });

    test('that the limit cut short are made anew after a restart', () async {
      const d = 'wss://d.test';
      final lists = {
        alice: [_a, _b],
        bob: [_c, d],
      };
      await PrecomputedStrategy().assign(
        restarted(_CurrentDirectory(lists)),
        _demand({alice, bob}, coverage: 2, maxRelays: 3),
      );
      await pumpEventQueue();

      final directory = _CurrentDirectory(lists);
      final cover = await PrecomputedStrategy().assign(
        restarted(directory),
        _demand({alice, bob}, coverage: 2),
      );
      expect(directory.lookups, 1);
      expect(cover.assignments.keys, unorderedEquals([_a, _b, _c, d]));
    });

    test('give way to refused relays and to configured ones', () async {
      await pickAndSave();
      final directory = _CurrentDirectory({
        alice: [_c],
        bob: [_c],
      });
      final context = MemoryGossip(refused: {_a})
        ..directory = directory
        ..relaySets = store
        ..configured.add(bob);
      final cover = await PrecomputedStrategy().assign(
        context,
        _demand({alice, bob}),
      );
      expect(cover.assignments, {
        _c: {alice, bob},
      });
    });

    test('are neither saved nor loaded unless wanted', () async {
      await pickAndSave();
      final before = saved();
      final directory = _CurrentDirectory({
        alice: [_c],
      });
      final cover = await PrecomputedStrategy(isPersistent: false)
          .assign(restarted(directory), _demand({alice}));
      await pumpEventQueue();
      expect(cover.assignments.keys, [_c]);
      expect(saved(), same(before));
    });

    test('are saved with a later request if saving failed', () async {
      final interval = PrecomputedStrategy.saveInterval;
      addTearDown(() => PrecomputedStrategy.saveInterval = interval);
      final failing = _CountingStore(store)..isBroken = true;
      final context = restarted(
        _CurrentDirectory({
          alice: [_a],
        }),
      )..relaySets = failing;
      final strategy = PrecomputedStrategy();
      Future<void> request() async {
        await strategy.assign(context, _demand({alice}));
        await pumpEventQueue();
      }

      await request();
      failing.isBroken = false;
      await request();
      expect(failing.saves, 1);
      expect(store.relaySets, isEmpty);

      PrecomputedStrategy.saveInterval = Duration.zero;
      await request();
      expect(saved().relaysMap.keys, [_a]);
      await request();
      expect(failing.saves, 2);
    });

    test('that cannot be loaded or saved are done without', () async {
      final cover = await PrecomputedStrategy().assign(
        restarted(
          _CurrentDirectory({
            alice: [_a],
          }),
        )..relaySets = _BrokenStore(),
        _demand({alice}),
      );
      await pumpEventQueue();
      expect(cover.assignments.keys, [_a]);
    });
  });
}

RelayLookupResult _result(
  Set<String> pubkeys,
  RelayDirection direction,
  Map<String, List<String>> lists, {
  bool isStale = false,
}) => RelayLookupResult(
  direction: direction,
  byPubkey: {
    for (final pubkey in pubkeys)
      pubkey: switch (lists[pubkey]) {
        final relays? when relays.isNotEmpty => PubkeyRelays(
          pubkey: pubkey,
          status: RelayListStatus.found,
          declared: relays.map(
            (url) => RelayAssociation(url, RelayEvidence.nip65),
          ),
          isStale: isStale,
        ),
        final _? => PubkeyRelays(
          pubkey: pubkey,
          status: RelayListStatus.absent,
        ),
        null => PubkeyRelays(pubkey: pubkey, status: RelayListStatus.unknown),
      },
  },
);

class _CurrentDirectory implements RelayDirectory {
  final Map<String, List<String>> lists;
  int lookups = 0;

  _CurrentDirectory(this.lists);

  @override
  Future<RelayLookupResult> resolve(
    Set<String> pubkeys, {
    required RelayDirection direction,
    Iterable<RelayHint> hints = const [],
    Future<void>? cancelled,
    bool acceptsOutdated = false,
  }) async {
    lookups++;
    return _result(pubkeys, direction, lists);
  }
}

/// Has outdated lists, and newer ones once [answer] is called.
class _LaggingDirectory implements RelayDirectory {
  final Map<String, List<String>> outdated;
  final Completer<Map<String, List<String>>?> _answer = Completer();
  int lookups = 0;
  int running = 0;

  _LaggingDirectory(this.outdated);

  void answer(Map<String, List<String>>? lists) => _answer.complete(lists);

  @override
  Future<RelayLookupResult> resolve(
    Set<String> pubkeys, {
    required RelayDirection direction,
    Iterable<RelayHint> hints = const [],
    Future<void>? cancelled,
    bool acceptsOutdated = false,
  }) async {
    lookups++;
    if (acceptsOutdated) {
      return _result(pubkeys, direction, outdated, isStale: true);
    }
    running++;
    final newer = await _answer.future;
    running--;
    return _result(
      pubkeys,
      direction,
      newer ?? outdated,
      isStale: newer == null,
    );
  }
}

class _CountingStore implements RelaySetStore {
  final RelaySetStore _store;
  int loads = 0;
  int saves = 0;
  bool isBroken = false;

  _CountingStore(this._store);

  @override
  Future<RelaySet?> loadRelaySet(String name, String pubKey) {
    loads++;
    return _store.loadRelaySet(name, pubKey);
  }

  @override
  Future<void> saveRelaySet(RelaySet relaySet) {
    saves++;
    if (isBroken) return Future.error(StateError('disk is full'));
    return _store.saveRelaySet(relaySet);
  }

  @override
  Future<void> removeAllRelaySets() => _store.removeAllRelaySets();

  @override
  Future<void> removeRelaySet(String name, String pubKey) =>
      _store.removeRelaySet(name, pubKey);
}

class _BrokenStore implements RelaySetStore {
  @override
  Future<RelaySet?> loadRelaySet(String name, String pubKey) =>
      Future.error(StateError('cache is broken'));

  @override
  Future<void> saveRelaySet(RelaySet relaySet) =>
      throw StateError('disk is full');

  @override
  Future<void> removeAllRelaySets() async {}

  @override
  Future<void> removeRelaySet(String name, String pubKey) async {}
}
