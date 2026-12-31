import 'dart:async';
import 'dart:math';

import 'package:meta/meta.dart';
import 'package:ndk_core/domain_layer/entities/pubkey_mapping.dart';
import 'package:ndk_core/domain_layer/entities/read_write.dart';
import 'package:ndk_core/domain_layer/entities/read_write_marker.dart';
import 'package:ndk_core/domain_layer/entities/relay_set.dart';
import 'package:ndk_core/shared/logger/logger.dart';

import '../../repositories/stores/relay_set_store.dart';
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

/// Picks relays anew for each request, by the known relay lists and by how
/// relays are doing. Suits lookups of a few users.
///
/// A request does not wait for newer lists of users that have one. These are
/// looked up in the background, for the next request.
@experimental
class DynamicStrategy extends GossipStrategy {
  /// Creates the strategy.
  const DynamicStrategy() : super._();

  @override
  Future<RelayCover> assign(GossipContext context, ReadDemand demand) async =>
      _cover(
        context,
        demand,
        _acceptedRelays(demand, await _lookUp(context, demand, demand.pubkeys)),
      );
}

/// Picks relays once and keeps to them, so that requests for the same users
/// share connections. Suits feeds that are requested again and again.
///
/// Picks outlive a restart of the application when they are saved. There is no
/// point at which all of them are made anew: a user gets another pick once
/// theirs gets old, asks for more relays than it has, or contains a relay that
/// fails or is no longer allowed.
///
/// Requests do not wait for newer relay lists of users that have one, nor for
/// users known to have none. These are looked up in the background, and picks
/// follow the lists found.
@experimental
class PrecomputedStrategy extends GossipStrategy {
  /// how long to keep to a pick
  final Duration maxAge;

  /// how many picks to keep, the oldest are forgotten first
  final int maxEntries;

  /// whether to save picks in the cache of the `Ndk` and to start with those
  /// saved before
  final bool isPersistent;

  final Map<_PickKey, _Pick> _picks = {};
  final Set<_PickKey> _renewing = {};
  final Map<RelayDirection, Future<void>> _restored = {};
  final Set<RelayDirection> _unsaved = {};
  final Map<RelayDirection, DateTime> _savedAt = {};

  static const _outdatedListMaxAge = Duration(minutes: 10);
  static const _absenceMaxAge = Duration(minutes: 5);

  /// how long to wait between two saves, also after one that failed
  @visibleForTesting
  static Duration saveInterval = const Duration(seconds: 10);

  /// Creates a strategy that picks relays when they are first needed.
  PrecomputedStrategy({
    this.maxAge = const Duration(days: 1),
    this.maxEntries = 10000,
    this.isPersistent = true,
  }) : super._();

  /// Creates a strategy that starts with the relays of [relaySet], which do not
  /// get old. Nothing is saved.
  factory PrecomputedStrategy.from(RelaySet relaySet) =>
      PrecomputedStrategy(isPersistent: false)
        .._picks.addAll({
          for (final MapEntry(key: pubkey, value: relays) in _relaysByPubkey(
            relaySet,
          ).entries)
            (relaySet.direction, pubkey): _Pick(relays),
        });

  @override
  Future<RelayCover> assign(GossipContext context, ReadDemand demand) async {
    await _restore(context, demand);
    final kept = {
      if (demand.failedRelay == null)
        for (final pubkey in demand.pubkeys)
          if (_picks[(demand.direction, pubkey)] case final pick?
              when _isUsable(context, demand, pubkey, pick))
            pubkey: pick,
    };
    final others = demand.pubkeys.difference(kept.keys.toSet());
    final found = others.isEmpty
        ? const <String, PubkeyRelays>{}
        : await _lookUp(context, demand, others);
    final cover = _cover(context, demand, {
      for (final MapEntry(key: pubkey, value: pick) in kept.entries)
        pubkey: pick.relays,
      ..._acceptedRelays(demand, found),
    });
    _remember(context, demand, found, cover);
    _renew(context, demand, {
      for (final MapEntry(key: pubkey, value: pick) in kept.entries)
        if (pick.isAbsence && !_isWithin(pick.at, _absenceMaxAge)) pubkey,
      if (demand.failedRelay == null)
        for (final relays in found.values)
          if (_isOutdated(context, relays)) relays.pubkey,
    });
    _save(context, demand.direction);
    return cover;
  }

  bool _isUsable(
    GossipContext context,
    ReadDemand demand,
    String pubkey,
    _Pick pick,
  ) =>
      pick.isAbsence ||
      (pick.at == null ||
              _isWithin(
                pick.at,
                pick.isFromOutdatedList && _outdatedListMaxAge < maxAge
                    ? _outdatedListMaxAge
                    : maxAge,
              )) &&
          (pick.coverage ?? demand.coverage) >= demand.coverage &&
          pick.relays.every(
            (url) => context.isAllowed(url) && demand.accepts(pubkey, url),
          );

  void _remember(
    GossipContext context,
    ReadDemand demand,
    Map<String, PubkeyRelays> found,
    RelayCover cover,
  ) {
    final relaysOf = <String, Set<String>>{};
    for (final MapEntry(key: url, value: assigned)
        in cover.assignments.entries) {
      for (final pubkey in assigned.where(found.containsKey)) {
        relaysOf.putIfAbsent(pubkey, () => {}).add(url);
      }
    }
    for (final MapEntry(key: pubkey, value: known) in found.entries) {
      final relays = relaysOf[pubkey];
      if (relays == null && (demand.failedRelay != null || !_isAbsent(known))) {
        continue;
      }
      final key = (demand.direction, pubkey);
      final previous = demand.failedRelay == null ? null : _picks[key];
      final candidates = known.declaredUrls
          .where((url) => demand.accepts(pubkey, url))
          .toSet();
      final isCut =
          relays != null &&
          relays.length < demand.coverage &&
          relays.length < candidates.length;
      final pick = _Pick(
        {...?previous?.relays, ...?relays}..remove(demand.failedRelay),
        coverage: isCut
            ? relays.length
            : previous == null
            ? demand.coverage
            : previous.coverage,
        at: DateTime.now(),
        isFromOutdatedList: _isOutdated(context, known),
      );
      _picks
        ..remove(key)
        ..[key] = pick;
      if (!pick.isFromOutdatedList) _unsaved.add(demand.direction);
    }
    _forgetOldest();
  }

  void _forgetOldest() {
    if (_picks.length <= maxEntries) return;
    _picks.keys
        .take(_picks.length - maxEntries)
        .toList()
        .forEach(_picks.remove);
  }

  /// Makes the picks of [pubkeys] anew once their relay lists are looked up.
  void _renew(GossipContext context, ReadDemand demand, Set<String> pubkeys) {
    final keys = {
      for (final pubkey in pubkeys)
        if (_renewing.add((demand.direction, pubkey)))
          (demand.direction, pubkey),
    };
    if (keys.isEmpty) return;
    unawaited(
      _renewNow(context, demand, {
        for (final (_, pubkey) in keys) pubkey,
      }).whenComplete(() => _renewing.removeAll(keys)),
    );
  }

  Future<void> _renewNow(
    GossipContext context,
    ReadDemand demand,
    Set<String> pubkeys,
  ) async {
    final result = await context.directory.resolve(
      pubkeys,
      direction: demand.direction,
    );
    final current = {
      for (final MapEntry(key: pubkey, value: relays)
          in result.byPubkey.entries)
        if (relays.status != RelayListStatus.unknown && !relays.isStale)
          pubkey: relays,
    };
    if (current.isEmpty) return;
    final cover = _cover(context, demand, {
      for (final pubkey in demand.pubkeys)
        if (_picks[(demand.direction, pubkey)] case final pick?)
          pubkey: pick.relays.where(context.isAllowed),
      for (final MapEntry(key: pubkey, value: relays) in current.entries)
        pubkey: relays.declaredUrls,
    });
    _remember(
      context,
      ReadDemand(
        pubkeys: pubkeys,
        direction: demand.direction,
        coverage: demand.coverage,
        maxRelays: demand.maxRelays,
        accepts: (_, _) => true,
        ended: demand.ended,
        usedRelays: demand.usedRelays,
      ),
      current,
      cover,
    );
    _save(context, demand.direction);
  }

  Future<void> _restore(GossipContext context, ReadDemand demand) async {
    final store = context.relaySets;
    if (!isPersistent || store == null) return;
    await Future.any([
      _restored[demand.direction] ??= _load(context, store, demand.direction),
      demand.ended,
    ]);
  }

  Future<void> _load(
    GossipContext context,
    RelaySetStore store,
    RelayDirection direction,
  ) async {
    final RelaySet? saved;
    try {
      saved = await store.loadRelaySet(_nameOf(direction), '');
    } catch (error, stackTrace) {
      Logger.log.w(
        () => 'could not load the relays picked before',
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }
    final createdAt = saved?.createdAt;
    if (saved == null || createdAt == null) return;
    final at = DateTime.fromMillisecondsSinceEpoch(createdAt * 1000);
    final relaysOf = _relaysByPubkey(saved);
    final missing = {
      for (final NotCoveredPubKey(:pubKey, :coverage)
          in saved.notCoveredPubkeys)
        pubKey: coverage,
    };
    final isCurrent = _isWithin(at, maxAge);
    for (final pubkey in {...relaysOf.keys, ...missing.keys}) {
      final relays = relaysOf[pubkey] ?? const {};
      if (!isValidPubkey(pubkey) ||
          context.isConfigured(pubkey) ||
          relays.isNotEmpty && !isCurrent) {
        continue;
      }
      _picks.putIfAbsent(
        (direction, pubkey),
        () => _Pick(
          relays,
          coverage: saved!.relayMinCountPerPubkey - (missing[pubkey] ?? 0),
          at: at,
        ),
      );
    }
    _forgetOldest();
  }

  /// Saves the picks if they changed, but not all the time. What is left out is
  /// saved with a later request.
  void _save(GossipContext context, RelayDirection direction) {
    final store = context.relaySets;
    if (!isPersistent ||
        store == null ||
        _isWithin(_savedAt[direction], saveInterval) ||
        !_unsaved.remove(direction)) {
      return;
    }
    _savedAt[direction] = DateTime.now();
    unawaited(_saveNow(context, store, direction));
  }

  Future<void> _saveNow(
    GossipContext context,
    RelaySetStore store,
    RelayDirection direction,
  ) async {
    try {
      await store.saveRelaySet(_toRelaySet(context, direction));
    } catch (error, stackTrace) {
      _unsaved.add(direction);
      Logger.log.w(
        () => 'could not save the relays picked',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// The picks to save. They count as old as the oldest of them.
  RelaySet _toRelaySet(GossipContext context, RelayDirection direction) {
    final picks = {
      for (final MapEntry(key: (ofDirection, pubkey), value: pick)
          in _picks.entries)
        if (ofDirection == direction &&
            !pick.isFromOutdatedList &&
            !context.isConfigured(pubkey) &&
            _isWithin(pick.at, maxAge))
          pubkey: pick,
    };
    var coverage = 0;
    var createdAt = DateTime.now();
    for (final pick in picks.values) {
      coverage = max(coverage, pick.coverage ?? 0);
      if (pick.at case final at? when at.isBefore(createdAt)) createdAt = at;
    }
    final marker = direction == RelayDirection.outbox
        ? ReadWriteMarker.writeOnly
        : ReadWriteMarker.readOnly;
    final relaysMap = <String, List<PubkeyMapping>>{};
    for (final MapEntry(key: pubkey, value: pick) in picks.entries) {
      for (final url in pick.relays) {
        relaysMap
            .putIfAbsent(url, () => [])
            .add(PubkeyMapping(pubKey: pubkey, rwMarker: marker));
      }
    }
    return RelaySet(
      name: _nameOf(direction),
      pubKey: '',
      relayMinCountPerPubkey: coverage,
      direction: direction,
      relaysMap: relaysMap,
      notCoveredPubkeys: [
        for (final MapEntry(key: pubkey, value: pick) in picks.entries)
          if (pick.isAbsence)
            NotCoveredPubKey(pubkey, coverage)
          else if (coverage - (pick.coverage ?? 0) case final missing
              when missing > 0)
            NotCoveredPubKey(pubkey, missing),
      ],
      createdAt: createdAt.millisecondsSinceEpoch ~/ 1000,
    );
  }

  static String _nameOf(RelayDirection direction) =>
      'gossip-picks-${direction.name}';

  static bool _isAbsent(PubkeyRelays relays) =>
      relays.status != RelayListStatus.unknown &&
      !relays.isStale &&
      relays.declaredUrls.isEmpty;

  /// Whether a newer list of [relays] may be found.
  static bool _isOutdated(GossipContext context, PubkeyRelays relays) =>
      relays.status != RelayListStatus.unknown &&
      relays.isStale &&
      context.discoveryRelays.isNotEmpty;

  static bool _isWithin(DateTime? moment, Duration maxAge) =>
      moment != null && DateTime.now().difference(moment).abs() < maxAge;

  static Map<String, Set<String>> _relaysByPubkey(RelaySet relaySet) {
    final relaysOf = <String, Set<String>>{};
    for (final MapEntry(key: url, value: mappings)
        in relaySet.relaysMap.entries) {
      final relayUrl = usableRelayUrl(url);
      if (relayUrl == null) continue;
      for (final mapping in mappings) {
        relaysOf.putIfAbsent(mapping.pubKey, () => {}).add(relayUrl);
      }
    }
    return relaysOf;
  }
}

typedef _PickKey = (RelayDirection, String);

/// The relays picked for a user, none if the user is known to have none.
class _Pick {
  final Set<String> relays;
  final int? coverage;
  final DateTime? at;
  final bool isFromOutdatedList;

  const _Pick(
    this.relays, {
    this.coverage,
    this.at,
    this.isFromOutdatedList = false,
  });

  bool get isAbsence => relays.isEmpty;
}

Future<Map<String, PubkeyRelays>> _lookUp(
  GossipContext context,
  ReadDemand demand,
  Set<String> pubkeys,
) async => (await context.directory.resolve(
  pubkeys,
  direction: demand.direction,
  cancelled: demand.ended,
  acceptsOutdated: true,
)).byPubkey;

Map<String, Iterable<String>> _acceptedRelays(
  ReadDemand demand,
  Map<String, PubkeyRelays> found,
) => {
  for (final MapEntry(key: pubkey, value: relays) in found.entries)
    pubkey: relays.declaredUrls.where((url) => demand.accepts(pubkey, url)),
};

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
