import 'package:ndk_core/shared/nips/nip01/event_kind_classification.dart';

import 'relay_list_events.dart';

const Set<int> _privateKinds = {4, 13, 14, 15, 444, 445, 1059};

/// The tag that ties an event to a relay-based group (NIP-29).
const String groupTag = 'h';

/// Whether declared relays say where events of [kind] belong. Private and
/// ephemeral ones have rules of their own.
bool isGossipKind(int kind) =>
    !_privateKinds.contains(kind) &&
    !EventKindClassification.isEphemeralKind(kind);

/// The author of the event at [coordinate], null if it is not a coordinate.
String? coordinateAuthor(String coordinate) {
  final parts = coordinate.split(':');
  return parts.length > 2 &&
          int.tryParse(parts[0]) != null &&
          isValidPubkey(parts[1])
      ? parts[1]
      : null;
}
