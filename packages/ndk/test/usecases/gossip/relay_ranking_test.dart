import 'dart:math';

import 'package:ndk/domain_layer/usecases/gossip/relay_ranking.dart';
import 'package:ndk_core/domain_layer/entities/relay_health.dart';
import 'package:test/test.dart';

const _a = 'wss://a.test';
const _b = 'wss://b.test';
const _c = 'wss://c.test';
const _d = 'wss://d.test';

void main() {
  group('coverPubkeys', () {
    test('takes the relay that serves the most uncovered pubkeys', () {
      final cover = coverPubkeys(const {
        'p1': [_a, _b],
        'p2': [_a, _b],
        'p3': [_a, _c],
        'p4': [_c],
      }, coverage: 1);

      expect(cover.assignments, {
        _a: {'p1', 'p2', 'p3'},
        _c: {'p4'},
      });
      expect(cover.assignments.keys, [_a, _c]);
      expect(cover.missing, isEmpty);
    });

    test('ranks by what is still uncovered, not by the initial count', () {
      final cover = coverPubkeys(const {
        'p1': [_a, _b],
        'p2': [_a, _b],
        'p3': [_a],
        'p4': [_a],
        'p5': [_b],
        'p6': [_c],
        'p7': [_c],
      }, coverage: 1);
      expect(cover.assignments.keys, [_a, _c, _b]);
    });

    test('counts distinct relays and reports what is missing', () {
      final cover = coverPubkeys(const {
        'p1': ['$_a/', _a, 'WSS://A.test'],
        'p2': [_a, _b, _c],
        'p3': [],
      }, coverage: 2);

      expect(cover.assignments, {
        _a: {'p1', 'p2'},
        _b: {'p2'},
      });
      expect(cover.missing, {'p1': 1, 'p3': 2});
    });

    test('breaks ties by failures, then connection, then url', () {
      List<String> pick(Map<String, RelayHealth> health) => coverPubkeys(
        const {
          'p1': [_d, _c, _b, _a],
        },
        coverage: 4,
        health: health,
      ).assignments.keys.toList();

      expect(pick(const {}), [_a, _b, _c, _d]);
      expect(
        pick(const {
          _a: RelayHealth(successes: 1, failures: 3),
          _b: RelayHealth(successes: 3, failures: 1),
          _d: RelayHealth(isConnected: true, failures: 9),
        }),
        [_d, _c, _b, _a],
      );
    });

    test('a useful relay beats a healthier one', () {
      final cover = coverPubkeys(
        const {
          'p1': [_a, _b],
          'p2': [_a],
        },
        coverage: 1,
        health: const {
          _a: RelayHealth(failures: 5),
          _b: RelayHealth(isConnected: true),
        },
      );
      expect(cover.assignments.keys, [_a]);
    });

    test('replaces a failed relay without touching what is covered', () {
      final cover = coverPubkeys(
        const {
          'p1': [_a, _b],
          'p2': [_a],
        },
        coverage: 1,
        exclude: const {'WSS://A.test/'},
      );
      expect(cover.assignments, {
        _b: {'p1'},
      });
      expect(cover.missing, {'p2': 1});
    });

    test('a relay it returned can be excluded, whatever its spelling', () {
      const candidates = {
        'p1': ['$_a/path//'],
      };
      final first = coverPubkeys(candidates, coverage: 1);
      final second = coverPubkeys(
        candidates,
        coverage: 1,
        exclude: first.assignments.keys.toSet(),
      );
      expect(first.assignments, hasLength(1));
      expect(second.assignments, isEmpty);
    });

    test('stops at the relay limit', () {
      final cover = coverPubkeys(
        const {
          'p1': [_a],
          'p2': [_b],
        },
        coverage: 1,
        maxRelays: 1,
      );
      expect(cover.assignments.keys, [_a]);
      expect(cover.missing, {'p2': 1});
    });

    test('stays fast when nobody shares a relay', () {
      final elapsed = Stopwatch()..start();
      final cover = coverPubkeys({
        for (var p = 0; p < 3000; p++)
          'p$p': [for (var r = 0; r < 20; r++) 'wss://r$p-$r.test'],
      }, coverage: 2);
      expect(cover.assignments, hasLength(6000));
      expect(elapsed.elapsed, lessThan(const Duration(seconds: 5)));
    });

    test('does not depend on input order and never over-assigns', () {
      final random = Random(7);
      final candidates = {
        for (var p = 0; p < 1000; p++)
          'p$p': [
            for (var r = 0; r < 6; r++)
              'wss://r${pow(random.nextDouble(), 3) * 900 ~/ 1}.test',
          ],
      };
      final cover = coverPubkeys(candidates, coverage: 2);
      final shuffled = coverPubkeys({
        for (final entry in candidates.entries.toList()..shuffle(random))
          entry.key: [...entry.value]..shuffle(random),
      }, coverage: 2);

      expect(shuffled.assignments, cover.assignments);
      expect(
        shuffled.assignments.keys.toList(),
        cover.assignments.keys.toList(),
      );
      for (final MapEntry(key: pubkey, value: urls) in candidates.entries) {
        final assigned = cover.assignments.entries
            .where((entry) => entry.value.contains(pubkey))
            .map((entry) => entry.key);
        expect(urls, containsAll(assigned));
        expect(assigned.length + (cover.missing[pubkey] ?? 0), 2);
      }
    });
  });

  group('selectDestinations', () {
    test('keeps every declared relay within the limit, merging shared', () {
      final destinations = selectDestinations(
        const {
          'alice': [_a, _b],
          'bob': [_b, _c],
          'carol': [_c, _d],
        },
        maxPerPubkey: 5,
        maxTargets: 20,
      );
      expect(destinations.targets, {
        _a: {'alice'},
        _b: {'alice', 'bob'},
        _c: {'bob', 'carol'},
        _d: {'carol'},
      });
      expect(destinations.unreached, isEmpty);
    });

    test('follows the declared order, failing relays last', () {
      Iterable<String> pick(Map<String, RelayHealth> health) =>
          selectDestinations(
            const {
              'bob': [_d, _c, _a],
            },
            maxPerPubkey: 2,
            maxTargets: 20,
            health: health,
          ).targets.keys;

      expect(pick(const {}), [_d, _c]);
      expect(pick(const {_d: RelayHealth(failures: 2)}), [_c, _a]);
      expect(pick(const {_a: RelayHealth(isConnected: true)}), [
        _d,
        _c,
      ], reason: 'being connected says nothing about where bob reads');
    });

    test('everyone is reached before anyone gets a second relay', () {
      final destinations = selectDestinations(
        const {
          'alice': [_a, _b],
          'bob': [_c],
          'carol': [_d],
        },
        maxPerPubkey: 5,
        maxTargets: 2,
      );
      expect(destinations.targets.keys, [_a, _c]);
      expect(destinations.unreached, {'carol'});
    });

    test('a shared relay still serves when the limit is reached', () {
      final destinations = selectDestinations(
        const {
          'alice': [_a],
          'bob': [_b, _a],
        },
        maxPerPubkey: 1,
        maxTargets: 1,
      );
      expect(destinations.targets, {
        _a: {'alice', 'bob'},
      });
      expect(destinations.unreached, isEmpty);
    });

    test('reaches as many as the limit allows, in any order', () {
      const declared = {
        'bob': [_b, _a],
        'alice': [_a],
      };
      for (final pubkeys in [
        ['bob', 'alice'],
        ['alice', 'bob'],
      ]) {
        final destinations = selectDestinations(
          {for (final pubkey in pubkeys) pubkey: declared[pubkey]!},
          maxPerPubkey: 5,
          maxTargets: 1,
        );
        expect(destinations.targets, {
          _a: {'alice', 'bob'},
        });
        expect(destinations.unreached, isEmpty);
      }
    });

    test('drops excluded and invalid relays', () {
      final destinations = selectDestinations(
        const {
          'bob': [_a, 'nonsense', '$_b/'],
          'carol': [_a],
        },
        maxPerPubkey: 5,
        maxTargets: 20,
        exclude: const {'WSS://A.test/'},
      );
      expect(destinations.targets, {
        _b: {'bob'},
      });
      expect(destinations.unreached, {'carol'});
    });

    test(
      'chosen relays are targets, and count for those who declared them',
      () {
        final result = selectDestinations(
          const {
            'p1': [_a, _b, _c],
            'p2': [_d],
          },
          maxPerPubkey: 2,
          maxTargets: 10,
          chosen: {'$_c/', 'wss://mine.test'},
        );
        expect(result.targets, {
          _c: {'p1'},
          'wss://mine.test': <String>{},
          _a: {'p1'},
          _d: {'p2'},
        });
        expect(result.unreached, isEmpty);
      },
    );

    test('chosen relays use up the limit', () {
      final result = selectDestinations(
        const {
          'p1': [_a],
          'p2': [_b, _c],
          'p3': [_c],
        },
        maxPerPubkey: 1,
        maxTargets: 2,
        chosen: const {_a},
      );
      expect(result.targets, {
        _a: {'p1'},
        _c: {'p2', 'p3'},
      });
      expect(
        selectDestinations(
          const {
            'p1': [_b],
          },
          maxPerPubkey: 1,
          maxTargets: 1,
          chosen: const {_a},
        ).unreached,
        {'p1'},
      );
    });
  });
}
