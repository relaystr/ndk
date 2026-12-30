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

  /// How long the broadcast may take, planning included. Null when unknown.
  final Duration? timeout;

  /// Events this one is about that the caller has at hand, such as the ones a
  /// deletion removes. They help routing and are not sent.
  final List<Nip01Event> relatedEvents;

  /// creates a new [BroadcastDescriptor]
  BroadcastDescriptor({
    required this.broadcastId,
    required this.event,
    Iterable<String>? explicitRelays,
    this.auth,
    this.timeout,
    Iterable<Nip01Event> relatedEvents = const [],
  }) : relatedEvents = List.unmodifiable(relatedEvents),
       explicitRelays = explicitRelays == null
           ? null
           : List.unmodifiable(explicitRelays);
}
