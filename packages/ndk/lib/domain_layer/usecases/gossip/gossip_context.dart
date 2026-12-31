import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/read_write.dart';
import 'package:ndk_core/domain_layer/entities/read_write_marker.dart';
import 'package:ndk_core/domain_layer/entities/relay_health.dart';
import 'package:ndk_core/shared/logger/logger.dart';

import '../../../shared/helpers/event_reference.dart';
import '../../repositories/stores/relay_set_store.dart';
import 'gossip_relay_directory.dart';
import 'local_relay.dart';
import 'relay_associations.dart';
import 'relay_directory.dart';
import 'relay_discovery.dart';
import 'relay_list_events.dart';

/// Finds events by id without asking any relay.
abstract interface class KnownEvents {
  /// The known events among [ids]. They are verified.
  Future<List<Nip01Event>> load(Set<String> ids);
}

/// Looks up known events without failing or taking long.
extension FindKnownEvents on KnownEvents {
  /// The known events among the first [max] of [ids], by id. None if loading
  /// them fails or is not done when [ended] completes.
  Future<Map<String, Nip01Event>> find(
    Set<String> ids, {
    required int max,
    required Future<void> ended,
  }) async {
    final wanted = ids.where(isHexKey).take(max).toSet();
    if (wanted.isEmpty) return const {};
    try {
      final events = await Future.any([
        load(wanted),
        ended.then((_) => const <Nip01Event>[]),
      ]);
      return {
        for (final event in events)
          if (wanted.contains(event.id)) event.id: event,
      };
    } catch (error, stackTrace) {
      Logger.log.w(
        () => 'could not load referenced events',
        error: error,
        stackTrace: stackTrace,
      );
      return const {};
    }
  }
}

/// What the routing policies of gossip know about the network.
abstract interface class GossipContext {
  /// which relays users declared
  RelayDirectory get directory;

  /// events other events refer to
  KnownEvents get knownEvents;

  /// Relays that stand in for the ones nobody declared, normalized and without
  /// those [isAllowed] refuses.
  List<String> get fallbackRelays;

  /// Relays that collect relay lists, normalized and without those [isAllowed]
  /// refuses.
  List<String> get discoveryRelays;

  /// whether the application permits [relayUrl], which is normalized
  bool isAllowed(String relayUrl);

  /// What was recently observed about relays, by normalized url.
  Map<String, RelayHealth> get relayHealth;

  /// Where relays that were picked are kept, null if they cannot be.
  RelaySetStore? get relaySets;

  /// whether the application names the relays of [pubkey] itself
  bool isConfigured(String pubkey);
}

/// What an NDK instance provides so that gossip can route for it.
class GossipServices {
  /// where relay lists are kept
  final RelayListStore relayLists;

  /// asks relays for relay lists
  final RelayListQuery relayListQuery;

  /// events other events refer to
  final KnownEvents knownEvents;

  /// where relays that were picked are kept
  final RelaySetStore relaySets;

  /// where to go when nobody declared a relay
  final Iterable<String> fallbackRelays;

  /// whether the instance permits a relay, given its normalized url
  final bool Function(String relayUrl) isAllowed;

  /// what was recently observed about relays, by normalized url
  final Map<String, RelayHealth> Function() relayHealth;

  /// Creates the services.
  const GossipServices({
    required this.relayLists,
    required this.relayListQuery,
    required this.knownEvents,
    required this.relaySets,
    required this.fallbackRelays,
    required this.isAllowed,
    required this.relayHealth,
  });
}

/// The [GossipContext] of an NDK instance.
///
/// Without one attached it knows no relays, not even to fall back to.
class AttachableGossipContext implements GossipContext, KnownEvents {
  final Set<String> _discoveryRelays;
  final Map<String, Map<String, ReadWriteMarker>> _configuredRelays;
  final bool _useContactLists;
  final Duration _discoveryTimeout;
  final bool Function(String relayUrl)? _isAllowed;
  final bool _allowLocalRelays;
  final Set<String> _configuredUrls;
  Set<String> _fallbackRelays = const {};
  GossipServices? _services;
  RelayDiscovery? _discovery;

  @override
  RelayDirectory directory = const _EmptyDirectory();

  /// Creates a context without an NDK instance.
  ///
  /// [discoveryTimeout] bounds the queries for relay lists, which may go on
  /// after a lookup stopped waiting for them.
  AttachableGossipContext({
    required Iterable<String> discoveryRelays,
    required this._configuredRelays,
    required this._useContactLists,
    required Duration lookupTimeout,
    required this._isAllowed,
    this._allowLocalRelays = false,
    Duration? discoveryTimeout,
  }) : _discoveryTimeout = discoveryTimeout ?? lookupTimeout,
       _discoveryRelays = _normalized(discoveryRelays),
       _configuredUrls = _normalized(
         _configuredRelays.values.expand((relays) => relays.keys),
       );

  /// Uses [services] from now on.
  ///
  /// [throws] [StateError] while other services are attached, as two instances
  /// would otherwise answer for each other.
  void attach(GossipServices services) {
    if (_services != null) {
      throw StateError(
        'This Gossip already routes for another Ndk. Create one per Ndk, or '
        'destroy the other Ndk first.',
      );
    }
    _services = services;
    _fallbackRelays = _normalized(services.fallbackRelays);
    final discovery = _discovery = RelayDiscovery(
      query: services.relayListQuery,
      store: services.relayLists,
      discoveryRelays: _discoveryRelays,
      isAllowed: isAllowed,
      timeout: _discoveryTimeout,
    );
    directory = GossipRelayDirectory(
      store: services.relayLists,
      discovery: discovery,
      configured: _configuredRelays,
      isAllowed: isAllowed,
      useContactLists: _useContactLists,
    );
  }

  /// Stops asking relays for lists if [services] are the ones attached. The
  /// known lists stay in use.
  void stopDiscovery(GossipServices services) {
    if (identical(_services, services)) _discovery?.dispose();
  }

  /// Forgets [services] if they are the ones attached.
  void detach(GossipServices services) {
    if (!identical(_services, services)) return;
    _discovery?.dispose();
    _discovery = null;
    _services = null;
    _fallbackRelays = const {};
    directory = const _EmptyDirectory();
  }

  @override
  KnownEvents get knownEvents => _services?.knownEvents ?? this;

  @override
  Future<List<Nip01Event>> load(Set<String> ids) async => const [];

  @override
  List<String> get fallbackRelays => _fallbackRelays.where(isAllowed).toList();

  @override
  List<String> get discoveryRelays =>
      _discoveryRelays.where(isAllowed).toList();

  @override
  bool isAllowed(String relayUrl) =>
      (_allowLocalRelays ||
          _isNamedByApplication(relayUrl) ||
          !isLocalRelayUrl(relayUrl)) &&
      (_isAllowed?.call(relayUrl) ?? true) &&
      (_services?.isAllowed(relayUrl) ?? true);

  bool _isNamedByApplication(String relayUrl) =>
      _fallbackRelays.contains(relayUrl) ||
      _discoveryRelays.contains(relayUrl) ||
      _configuredUrls.contains(relayUrl);

  @override
  Map<String, RelayHealth> get relayHealth =>
      _services?.relayHealth() ?? const {};

  @override
  RelaySetStore? get relaySets => _services?.relaySets;

  @override
  bool isConfigured(String pubkey) => _configuredRelays.containsKey(pubkey);

  static Set<String> _normalized(Iterable<String> urls) =>
      urls.map(usableRelayUrl).nonNulls.toSet();
}

class _EmptyDirectory implements RelayDirectory {
  const _EmptyDirectory();

  @override
  Future<RelayLookupResult> resolve(
    Set<String> pubkeys, {
    required RelayDirection direction,
    Iterable<RelayHint> hints = const [],
    Future<void>? cancelled,
    bool acceptsOutdated = false,
  }) async {
    Logger.log.w(
      () =>
          'This Gossip knows no relays: configure an Ndk with its '
          'requestRouting or broadcastRouting first',
    );
    return RelayLookupResult(
      direction: direction,
      byPubkey: {
        for (final pubkey in pubkeys)
          pubkey: PubkeyRelays(pubkey: pubkey, status: RelayListStatus.unknown),
      },
    );
  }
}
