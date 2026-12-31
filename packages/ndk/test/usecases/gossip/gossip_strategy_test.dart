import 'dart:async';

import 'package:ndk/domain_layer/usecases/gossip/gossip_strategy.dart';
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
}
