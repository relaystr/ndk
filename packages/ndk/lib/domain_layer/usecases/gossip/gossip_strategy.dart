import 'package:meta/meta.dart';
import 'package:ndk_core/domain_layer/entities/read_write.dart';
import 'package:ndk_core/domain_layer/entities/relay_set.dart';

import 'gossip_context.dart';
import 'relay_associations.dart';
import 'relay_list_events.dart';
import 'relay_ranking.dart';

/// Whom a request needs relays for.
class ReadDemand {
  /// whom to read from, or about
  final Set<String> pubkeys;

  /// whether to use the outboxes or the inboxes of the [pubkeys]
  final RelayDirection direction;

  /// from how many relays to read each of the [pubkeys]
  final int coverage;

  /// how many relays may be used, besides the [usedRelays]
  final int maxRelays;

  /// relays the request uses already, by normalized url
  final Set<String> usedRelays;

  /// whether a relay, given its normalized url, may be used for a pubkey
  final bool Function(String pubkey, String relayUrl) accepts;

  /// the relay to find a replacement for
  final String? failedRelay;

  /// completes when it is time to answer with what is known
  final Future<void> ended;

  /// Creates a demand.
  const ReadDemand({
    required this.pubkeys,
    required this.direction,
    required this.coverage,
    required this.maxRelays,
    required this.accepts,
    required this.ended,
    this.failedRelay,
    this.usedRelays = const {},
  });
}

/// Decides which relays to read from.
@experimental
sealed class GossipStrategy {
  const GossipStrategy._();

  /// Assigns relays to the pubkeys of [demand].
  Future<RelayCover> assign(GossipContext context, ReadDemand demand);
}

/// Picks relays anew for each request, by the current relay lists and by how
/// relays are doing. Suits lookups of a few users.
@experimental
class DynamicStrategy extends GossipStrategy {
  /// Creates the strategy.
  const DynamicStrategy() : super._();

  @override
  Future<RelayCover> assign(GossipContext context, ReadDemand demand) async =>
      _cover(
        context,
        demand,
        await _declaredRelays(context, demand, demand.pubkeys),
      );
}

/// Picks relays once and keeps to them, so that requests for the same users
/// share connections. Suits feeds that are requested again and again.
///
/// A pick is made anew when it gets old or when one of its relays fails or is
/// no longer allowed.
@experimental
class PrecomputedStrategy extends GossipStrategy {
  /// how long to keep to a pick
  final Duration maxAge;

  /// how many picks to keep, the oldest are forgotten first
  final int maxEntries;

  final Map<(RelayDirection, String), _Pick> _picks = {};

  /// Creates a strategy that picks relays when they are first needed.
  PrecomputedStrategy({
    this.maxAge = const Duration(hours: 1),
    this.maxEntries = 10000,
  }) : super._();

  /// Creates a strategy that starts with the relays of [relaySet], which do not
  /// get old.
  factory PrecomputedStrategy.from(RelaySet relaySet) {
    final relaysOf = <String, Set<String>>{};
    for (final MapEntry(key: url, value: mappings)
        in relaySet.relaysMap.entries) {
      final relayUrl = usableRelayUrl(url);
      if (relayUrl == null) continue;
      for (final mapping in mappings) {
        relaysOf.putIfAbsent(mapping.pubKey, () => {}).add(relayUrl);
      }
    }
    return PrecomputedStrategy()
      .._picks.addAll({
        for (final MapEntry(key: pubkey, value: relays) in relaysOf.entries)
          (relaySet.direction, pubkey): _Pick(relays),
      });
  }

  @override
  Future<RelayCover> assign(GossipContext context, ReadDemand demand) async {
    final kept = {
      if (demand.failedRelay == null)
        for (final pubkey in demand.pubkeys)
          if (_picks[(demand.direction, pubkey)] case final pick?
              when _isUsable(context, demand, pubkey, pick))
            pubkey: pick.relays,
    };
    final others = demand.pubkeys.difference(kept.keys.toSet());
    final declared = others.isEmpty
        ? const <String, Iterable<String>>{}
        : await _declaredRelays(context, demand, others);
    final cover = _cover(context, demand, {...kept, ...declared});
    _remember(demand, declared, cover);
    return cover;
  }

  bool _isUsable(
    GossipContext context,
    ReadDemand demand,
    String pubkey,
    _Pick pick,
  ) {
    final pickedAt = pick.at;
    return (pickedAt == null ||
            DateTime.now().difference(pickedAt).abs() < maxAge) &&
        (pick.coverage ?? demand.coverage) >= demand.coverage &&
        pick.relays.every(
          (url) => context.isAllowed(url) && demand.accepts(pubkey, url),
        );
  }

  void _remember(
    ReadDemand demand,
    Map<String, Iterable<String>> declared,
    RelayCover cover,
  ) {
    final relaysOf = <String, Set<String>>{};
    for (final MapEntry(key: url, value: assigned)
        in cover.assignments.entries) {
      for (final pubkey in assigned.where(declared.containsKey)) {
        relaysOf.putIfAbsent(pubkey, () => {}).add(url);
      }
    }
    for (final MapEntry(key: pubkey, value: relays) in relaysOf.entries) {
      final key = (demand.direction, pubkey);
      final previous = demand.failedRelay == null ? null : _picks.remove(key);
      final candidates = declared[pubkey]?.toSet().length ?? 0;
      final isCut =
          relays.length < demand.coverage && relays.length < candidates;
      _picks
        ..remove(key)
        ..[key] = _Pick(
          {...?previous?.relays, ...relays}..remove(demand.failedRelay),
          coverage: isCut
              ? relays.length
              : previous == null
              ? demand.coverage
              : previous.coverage,
          at: DateTime.now(),
        );
    }
    if (_picks.length > maxEntries) {
      _picks.keys
          .take(_picks.length - maxEntries)
          .toList()
          .forEach(_picks.remove);
    }
  }
}

class _Pick {
  final Set<String> relays;
  final int? coverage;
  final DateTime? at;

  const _Pick(this.relays, {this.coverage, this.at});
}

Future<Map<String, Iterable<String>>> _declaredRelays(
  GossipContext context,
  ReadDemand demand,
  Set<String> pubkeys,
) async {
  final found = await context.directory.resolve(
    pubkeys,
    direction: demand.direction,
    cancelled: demand.ended,
  );
  return {
    for (final PubkeyRelays(:pubkey, :declaredUrls) in found.byPubkey.values)
      pubkey: declaredUrls.where((url) => demand.accepts(pubkey, url)),
  };
}

RelayCover _cover(
  GossipContext context,
  ReadDemand demand,
  Map<String, Iterable<String>> candidates,
) => coverPubkeys(
  candidates,
  coverage: demand.coverage,
  health: context.relayHealth,
  maxRelays: demand.maxRelays,
  free: demand.usedRelays,
);
