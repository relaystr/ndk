import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/read_write.dart';

import 'relay_associations.dart';

/// Knows which relays users read from and write to.
abstract interface class RelayDirectory {
  /// Looks up the relays of [pubkeys] in [direction].
  ///
  /// The result has an entry for every pubkey, also when nothing was found, and
  /// the lookup never fails. [hints] only suggest relays for pubkeys without a
  /// list. Completing [cancelled] ends the lookup with what is known by then.
  /// With [acceptsOutdated] it does not wait for newer lists of pubkeys that have
  /// one. These are looked up in the background, for later.
  Future<RelayLookupResult> resolve(
    Set<String> pubkeys, {
    required RelayDirection direction,
    Iterable<RelayHint> hints,
    Future<void>? cancelled,
    bool acceptsOutdated,
  });
}

/// Where signed relay lists are kept.
abstract interface class RelayListStore {
  /// The current events of [pubkeys] with one of [kinds].
  Future<List<Nip01Event>> load(Set<String> pubkeys, List<int> kinds);

  /// Stores [events] unchanged, signatures included.
  Future<void> save(List<Nip01Event> events);
}
