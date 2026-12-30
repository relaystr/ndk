import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/read_write.dart';
import 'package:ndk_core/domain_layer/entities/read_write_marker.dart';
import 'package:ndk_core/domain_layer/entities/relay_health.dart';

import 'gossip_relay_directory.dart';
import 'relay_associations.dart';
import 'relay_directory.dart';
import 'relay_discovery.dart';
import 'relay_list_events.dart';

/// Finds events by id without asking any relay.
abstract interface class KnownEvents {
  /// The known events among [ids]. They are verified.
  Future<List<Nip01Event>> load(Set<String> ids);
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
}

/// What an NDK instance provides so that gossip can route for it.
class GossipServices {
  /// where relay lists are kept
  final RelayListStore relayLists;

  /// asks relays for relay lists
  final RelayListQuery relayListQuery;

  /// events other events refer to
  final KnownEvents knownEvents;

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
  final Duration _lookupTimeout;
  final bool Function(String relayUrl)? _isAllowed;
  GossipServices? _services;

  @override
  RelayDirectory directory = const _EmptyDirectory();

  /// Creates a context without an NDK instance.
  AttachableGossipContext({
    required Iterable<String> discoveryRelays,
    required this._configuredRelays,
    required this._useContactLists,
    required this._lookupTimeout,
    required this._isAllowed,
  }) : _discoveryRelays = _normalized(discoveryRelays);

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
    directory = GossipRelayDirectory(
      store: services.relayLists,
      discovery: RelayDiscovery(
        query: services.relayListQuery,
        store: services.relayLists,
        discoveryRelays: _discoveryRelays,
        isAllowed: isAllowed,
        timeout: _lookupTimeout,
      ),
      configured: _configuredRelays,
      isAllowed: isAllowed,
      useContactLists: _useContactLists,
    );
  }

  /// Forgets [services] if they are the ones attached.
  void detach(GossipServices services) {
    if (!identical(_services, services)) return;
    _services = null;
    directory = const _EmptyDirectory();
  }

  @override
  KnownEvents get knownEvents => _services?.knownEvents ?? this;

  @override
  Future<List<Nip01Event>> load(Set<String> ids) async => const [];

  @override
  List<String> get fallbackRelays =>
      _normalized(_services?.fallbackRelays ?? const [])
          .where(isAllowed)
          .toList();

  @override
  List<String> get discoveryRelays =>
      _discoveryRelays.where(isAllowed).toList();

  @override
  bool isAllowed(String relayUrl) =>
      (_isAllowed?.call(relayUrl) ?? true) &&
      (_services?.isAllowed(relayUrl) ?? true);

  @override
  Map<String, RelayHealth> get relayHealth =>
      _services?.relayHealth() ?? const {};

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
  }) async => RelayLookupResult(
    direction: direction,
    byPubkey: {
      for (final pubkey in pubkeys)
        pubkey: PubkeyRelays(pubkey: pubkey, status: RelayListStatus.unknown),
    },
  );
}
