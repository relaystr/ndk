import 'dart:async';

import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/read_write.dart';
import 'package:ndk_core/domain_layer/entities/read_write_marker.dart';
import 'package:ndk_core/shared/logger/logger.dart';

import 'relay_associations.dart';
import 'relay_directory.dart';
import 'relay_discovery.dart';
import 'relay_list_events.dart';

/// A [RelayDirectory] over signed relay lists.
///
/// Relays configured by the application replace whatever the user declared. A
/// NIP-65 list comes next, then kind-3 content if [useContactLists] is set.
/// Lists that are missing or no longer current are looked up when there is a
/// [RelayDiscovery].
class GossipRelayDirectory implements RelayDirectory {
  final RelayListStore _store;
  final RelayDiscovery? _discovery;
  final Map<String, Map<String, ReadWriteMarker>> _configured;
  final bool Function(String relayUrl) _isAllowed;

  /// whether kind-3 content counts for users without a NIP-65 list
  final bool useContactLists;

  /// how many declared relays are kept per user and direction
  final int maxDeclaredRelays;

  /// how many inferred relays are kept per user
  final int maxInferredRelays;

  /// Creates a directory that reads lists from [store].
  ///
  /// Without [discovery] it never uses the network.
  /// [configured] maps pubkeys to relays with their markers. Relays that
  /// [isAllowed] refuses are never returned.
  GossipRelayDirectory({
    required this._store,
    this._discovery,
    this._configured = const {},
    bool Function(String relayUrl)? isAllowed,
    this.useContactLists = false,
    this.maxDeclaredRelays = 20,
    this.maxInferredRelays = 3,
  }) : _isAllowed = isAllowed ?? ((_) => true);

  @override
  Future<RelayLookupResult> resolve(
    Set<String> pubkeys, {
    required RelayDirection direction,
    Iterable<RelayHint> hints = const [],
    Future<void>? cancelled,
    bool acceptsOutdated = false,
  }) async {
    final toLookUp = {
      for (final pubkey in pubkeys)
        if (!_configured.containsKey(pubkey) && isValidPubkey(pubkey)) pubkey,
    };
    final loading = _load(toLookUp);
    final loaded = cancelled == null
        ? await loading
        : await Future.any([
            loading,
            cancelled.then((_) => null, onError: (_, _) => null),
          ]);
    final lists = loaded ?? {};
    if (loaded != null) {
      await _refresh(
        lists,
        toLookUp,
        cancelled,
        acceptsOutdated: acceptsOutdated,
      );
    }
    final inferred = _inferredRelays(hints);

    return RelayLookupResult(
      direction: direction,
      byPubkey: {
        for (final pubkey in pubkeys)
          pubkey: _relaysOf(
            pubkey,
            direction: direction,
            list: _listOf(lists[pubkey]),
            inferred: inferred[pubkey] ?? const [],
          ),
      },
    );
  }

  Future<Map<String, RelayListEvents>> _load(Set<String> pubkeys) async {
    if (pubkeys.isEmpty) return {};
    final kinds = relayListKinds(contactLists: useContactLists);
    var events = const <Nip01Event>[];
    try {
      events = await _store.load(pubkeys, kinds);
    } catch (error, stackTrace) {
      Logger.log.w(
        () => 'could not load relay lists',
        error: error,
        stackTrace: stackTrace,
      );
    }
    return groupRelayLists(events, pubkeys: pubkeys, kinds: kinds);
  }

  Future<void> _refresh(
    Map<String, RelayListEvents> lists,
    Set<String> pubkeys,
    Future<void>? cancelled, {
    required bool acceptsOutdated,
  }) async {
    final discovery = _discovery;
    if (discovery == null) return;
    final awaited = <String>{};
    final inBackground = <String>{};
    for (final pubkey in pubkeys) {
      final list = _listOf(lists[pubkey]);
      if (_isCurrent(pubkey, list)) continue;
      (acceptsOutdated && list != null ? inBackground : awaited).add(pubkey);
    }
    final finding = awaited.isEmpty
        ? null
        : discovery.refresh(
            awaited,
            contactLists: useContactLists,
            cancelled: cancelled,
          );
    if (inBackground.isNotEmpty) {
      unawaited(discovery.refresh(inBackground, contactLists: useContactLists));
    }
    for (final event in await finding ?? const <Nip01Event>[]) {
      lists.putIfAbsent(event.pubKey, RelayListEvents.new).add(event);
    }
  }

  RelayListContent? _listOf(RelayListEvents? events) =>
      events?.content(contactLists: useContactLists);

  bool _isCurrent(String pubkey, RelayListContent? list) =>
      _discovery?.isCurrent(
        pubkey,
        contactLists: useContactLists,
        list: list?.version,
      ) ??
      false;

  PubkeyRelays _relaysOf(
    String pubkey, {
    required RelayDirection direction,
    required RelayListContent? list,
    required List<RelayAssociation> inferred,
  }) {
    final configured = _configured[pubkey];
    final relays = configured ?? list?.relays;
    final evidence = configured == null
        ? list?.version.evidence
        : RelayEvidence.configured;
    final checkedAt = _discovery?.checkedAt(
      pubkey,
      contactLists: useContactLists,
    );
    final isCurrent = _isCurrent(pubkey, list);
    if (relays == null || evidence == null) {
      return PubkeyRelays(
        pubkey: pubkey,
        status: isCurrent ? RelayListStatus.absent : RelayListStatus.unknown,
        inferred: inferred,
        checkedAt: checkedAt,
      );
    }
    final declared = _usable(
      relays.entries
          .where((entry) => direction.matchesMarker(entry.value))
          .map((entry) => entry.key),
    ).take(maxDeclaredRelays);
    return PubkeyRelays(
      pubkey: pubkey,
      status: declared.isEmpty
          ? RelayListStatus.noneUsable
          : RelayListStatus.found,
      declared: declared.map((url) => RelayAssociation(url, evidence)),
      checkedAt: checkedAt,
      isStale: configured == null && !isCurrent,
    );
  }

  Map<String, List<RelayAssociation>> _inferredRelays(
    Iterable<RelayHint> hints,
  ) {
    final inferred = <String, List<RelayAssociation>>{};
    for (final (observed, evidence) in const [
      (false, RelayEvidence.hint),
      (true, RelayEvidence.observed),
    ]) {
      for (final hint in hints.where((hint) => hint.isObserved == observed)) {
        final relays = inferred.putIfAbsent(hint.pubkey, () => []);
        if (relays.length >= maxInferredRelays) continue;
        final url = _usable([hint.relayUrl]).firstOrNull;
        if (url == null || relays.any((known) => known.relayUrl == url)) {
          continue;
        }
        relays.add(RelayAssociation(url, evidence));
      }
    }
    return inferred;
  }

  Set<String> _usable(Iterable<String> urls) => {
    for (final url in urls.map(usableRelayUrl))
      if (url != null && _isAllowed(url)) url,
  };
}
