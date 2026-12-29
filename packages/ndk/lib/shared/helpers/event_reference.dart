import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/shared/nips/nip01/event_kind_classification.dart';

/// Longest tag value copied from someone else's event into a new one.
const int kMaxCopiedTagLength = 1024;

final RegExp _hexKeyRegex = RegExp(r'^[0-9a-f]{64}$');

/// Whether [value] is an event id or a public key as NIP-01 writes them.
bool isHexKey(String value) =>
    value.length == 64 && _hexKeyRegex.hasMatch(value);

/// Returns the `kind:pubkey:d` coordinate of a replaceable or addressable
/// [event].
///
/// Returns null for any other kind, and when the `d` tag is longer than
/// [kMaxCopiedTagLength].
String? eventCoordinate(Nip01Event event) {
  if (EventKindClassification.isAddressableKind(event.kind)) {
    final dTag = event.getDtag() ?? "";
    if (dTag.length > kMaxCopiedTagLength) return null;
    return "${event.kind}:${event.pubKey}:$dTag";
  }
  if (EventKindClassification.isReplaceableKind(event.kind)) {
    return "${event.kind}:${event.pubKey}:";
  }
  return null;
}

/// Collects the `p` tags of a new event, one per public key, in the order the
/// keys were added.
class ParticipantTags {
  final Map<String, String?> _hints = {};

  /// Number of public keys collected.
  int get length => _hints.length;

  /// Adds [pubkey] unless it is already present. [hint] has to be safe to
  /// publish.
  void add(String pubkey, {String? hint}) =>
      _hints.putIfAbsent(pubkey, () => hint);

  /// Adds every key the caller names.
  ///
  /// [throws] [ArgumentError] when one is not a hex public key.
  void addMentions(Iterable<String> pubkeys) {
    for (final pubkey in pubkeys) {
      if (!isHexKey(pubkey)) {
        throw ArgumentError.value(
          pubkey,
          "mentions",
          "is not a lowercase hex public key",
        );
      }
      add(pubkey);
    }
  }

  /// The collected `p` tags.
  List<List<String>> toTags() => [
    for (final MapEntry(key: pubkey, value: hint) in _hints.entries)
      ["p", pubkey, ?hint],
  ];
}
