import '../auth_policy.dart';
import '../nip_01_event.dart';

/// Immutable input of one broadcast.
class BroadcastDescriptor {
  /// identifies this broadcast, two broadcasts of one event have different ids
  final String broadcastId;

  /// the signed event to publish
  final Nip01Event event;

  /// The only relays the caller permits, null when the caller left the choice
  /// to routing. An empty list permits none.
  final List<String>? explicitRelays;

  /// which identity this broadcast may be attributed to on relays (NIP-42)
  final AuthPolicy? auth;

  /// creates a new [BroadcastDescriptor]
  BroadcastDescriptor({
    required this.broadcastId,
    required this.event,
    Iterable<String>? explicitRelays,
    this.auth,
  }) : explicitRelays = explicitRelays == null
           ? null
           : List.unmodifiable(explicitRelays);
}
