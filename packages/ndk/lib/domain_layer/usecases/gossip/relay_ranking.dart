import 'package:collection/collection.dart';
import 'package:ndk_core/domain_layer/entities/relay_health.dart';

import 'relay_list_events.dart';

/// Which relays to read from to reach a set of pubkeys.
class RelayCover {
  /// the pubkeys to ask each relay for, most useful relay first
  final Map<String, Set<String>> assignments;

  /// how many relays each pubkey is short of the requested coverage
  final Map<String, int> missing;

  /// Creates a cover.
  RelayCover({
    required Map<String, Set<String>> assignments,
    required Map<String, int> missing,
  }) : assignments = Map.unmodifiable(assignments),
       missing = Map.unmodifiable(missing);
}

/// Picks few relays so that each pubkey is read from [coverage] of them.
///
/// [candidates] maps pubkeys to the relays that may serve them. Each step takes
/// the relay that serves the most pubkeys still short of coverage. Ties go to
/// the relay that fails less, then to a connected one, then to the lower url,
/// so equal input gives an equal result.
///
/// [health] is keyed by normalized url.
///
/// To replace a failed relay, pass only the pubkeys it leaves uncovered and
/// [exclude] what was already tried. At most [maxRelays] are picked, not
/// counting those in [free], which are in use already.
RelayCover coverPubkeys(
  Map<String, Iterable<String>> candidates, {
  required int coverage,
  Map<String, RelayHealth> health = const {},
  Set<String> exclude = const {},
  int? maxRelays,
  Set<String> free = const {},
}) {
  final ranking = _Ranking(health);
  final inUse = _normalized(free);
  final pubkeysOf = _byRelay(candidates, _normalized(exclude));
  final missing = {for (final pubkey in candidates.keys) pubkey: coverage}
    ..removeWhere((_, count) => count <= 0);
  final useful = {
    for (final MapEntry(key: url, value: pubkeys) in pubkeysOf.entries)
      url: pubkeys.where(missing.containsKey).length,
  };
  final relaysOf = <String, List<String>>{};
  for (final MapEntry(key: url, value: pubkeys) in pubkeysOf.entries) {
    for (final pubkey in pubkeys) {
      relaysOf.putIfAbsent(pubkey, () => []).add(url);
    }
  }

  final queue =
      HeapPriorityQueue<({String url, int count})>((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : ranking.compare(a.url, b.url);
      })..addAll(
        useful.entries.map((entry) => (url: entry.key, count: entry.value)),
      );

  final assignments = <String, Set<String>>{};
  var counted = 0;
  while (queue.isNotEmpty && missing.isNotEmpty) {
    final best = queue.removeFirst();
    final count = useful[best.url] ?? 0;
    if (count == 0) continue;
    final isFree = inUse.contains(best.url);
    if (!isFree && maxRelays != null && counted >= maxRelays) continue;
    if (count < best.count) {
      queue.add((url: best.url, count: count));
      continue;
    }
    final assigned = {...?pubkeysOf[best.url]?.where(missing.containsKey)};
    assignments[best.url] = assigned;
    if (!isFree) counted++;
    for (final pubkey in assigned) {
      final left = (missing[pubkey] ?? 1) - 1;
      if (left > 0) {
        missing[pubkey] = left;
        continue;
      }
      missing.remove(pubkey);
      for (final url in relaysOf[pubkey] ?? const <String>[]) {
        useful.update(url, (count) => count - 1);
      }
    }
  }
  return RelayCover(assignments: assignments, missing: missing);
}

/// Where to publish to reach a set of pubkeys.
class RelayDestinations {
  /// the pubkeys that declared each destination, first choice first
  final Map<String, Set<String>> targets;

  /// pubkeys that none of the [targets] serves
  final Set<String> unreached;

  /// Creates destinations.
  RelayDestinations({
    required Map<String, Set<String>> targets,
    required Set<String> unreached,
  }) : targets = Map.unmodifiable(targets),
       unreached = Set.unmodifiable(unreached);
}

/// Picks the relays to publish to, up to [maxPerPubkey] for each pubkey.
///
/// [declared] maps pubkeys to the relays they declared, in their order. Unlike
/// [coverPubkeys] this does not settle for the fewest relays, as a recipient
/// expects delivery on each of them. A relay already picked for another pubkey
/// comes first, then the one that fails less, then the order of the list.
///
/// [health] is keyed by normalized url.
///
/// The relays in [chosen] are targets whoever declared them. They count toward
/// [maxTargets], and toward the choices of the pubkeys that did declare them.
///
/// With more than [maxTargets] relays to pick, every pubkey gets its first
/// choice before anyone gets a second one. If that leaves pubkeys out, relays
/// that serve the most pubkeys come first instead.
RelayDestinations selectDestinations(
  Map<String, Iterable<String>> declared, {
  required int maxPerPubkey,
  required int maxTargets,
  Map<String, RelayHealth> health = const {},
  Set<String> chosen = const {},
  Set<String> exclude = const {},
}) {
  final excluded = _normalized(exclude);
  final fixed = _normalized(chosen).difference(excluded);
  final pubkeysOf = _byRelay(declared, excluded);
  final relaysOf = {
    for (final MapEntry(key: pubkey, value: urls) in declared.entries)
      pubkey: _normalized(urls).difference(excluded),
  };
  RelayDestinations pick(Set<String> preferred) {
    final targets = _pickTargets(
      relaysOf.values,
      initial: {...fixed, ...preferred},
      maxPerPubkey: maxPerPubkey,
      maxTargets: maxTargets,
      ranking: _Ranking(health),
    );
    final reached = {for (final url in targets) ...?pubkeysOf[url]};
    return RelayDestinations(
      targets: {for (final url in targets) url: pubkeysOf[url] ?? const {}},
      unreached: declared.keys.toSet().difference(reached),
    );
  }

  final byChoice = pick(const {});
  if (byChoice.unreached.isEmpty || byChoice.targets.length < maxTargets) {
    return byChoice;
  }
  final cover = coverPubkeys(
    {
      for (final MapEntry(key: pubkey, value: urls) in relaysOf.entries)
        if (urls.intersection(fixed).isEmpty) pubkey: urls,
    },
    coverage: 1,
    health: health,
    maxRelays: maxTargets - fixed.length,
  );
  final byReach = pick(cover.assignments.keys.toSet());
  return byReach.unreached.length < byChoice.unreached.length
      ? byReach
      : byChoice;
}

Set<String> _pickTargets(
  Iterable<Set<String>> relaysOfEach, {
  required Set<String> initial,
  required int maxPerPubkey,
  required int maxTargets,
  required _Ranking ranking,
}) {
  final targets = {...initial};
  final open = [for (final urls in relaysOfEach) urls.toList()];
  for (var round = 0; round < maxPerPubkey; round++) {
    for (final urls in open) {
      String? best;
      for (final url in urls) {
        final isTarget = targets.contains(url);
        if (!isTarget && targets.length >= maxTargets) continue;
        if (best == null ||
            isTarget && !targets.contains(best) ||
            isTarget == targets.contains(best) &&
                ranking.failureRate(url) < ranking.failureRate(best)) {
          best = url;
        }
      }
      if (best == null) continue;
      urls.remove(best);
      targets.add(best);
    }
  }
  return targets;
}

Set<String> _normalized(Iterable<String> urls) =>
    urls.map(usableRelayUrl).nonNulls.toSet();

Map<String, Set<String>> _byRelay(
  Map<String, Iterable<String>> relaysByPubkey,
  Set<String> exclude,
) {
  final pubkeysOf = <String, Set<String>>{};
  for (final MapEntry(key: pubkey, value: urls) in relaysByPubkey.entries) {
    for (final url in _normalized(urls).difference(exclude)) {
      pubkeysOf.putIfAbsent(url, () => {}).add(pubkey);
    }
  }
  return pubkeysOf;
}

class _Ranking {
  final Map<String, RelayHealth> _health;

  const _Ranking(this._health);

  double failureRate(String url) => _health[url]?.failureRate ?? 0;

  int compare(String a, String b) {
    final byFailures = failureRate(a).compareTo(failureRate(b));
    if (byFailures != 0) return byFailures;
    final aConnected = _health[a]?.isConnected ?? false;
    final bConnected = _health[b]?.isConnected ?? false;
    if (aConnected != bConnected) return aConnected ? -1 : 1;
    return a.compareTo(b);
  }
}
