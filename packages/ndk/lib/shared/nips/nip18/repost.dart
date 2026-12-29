import 'package:ndk_core/data_layer/models/nip_01_event_model.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/shared/nips/nip01/event_kind_classification.dart';

import '../../../domain_layer/usecases/broadcast/broadcast_exceptions.dart';
import '../../helpers/event_reference.dart';
import '../../helpers/relay_hint.dart';

/// NIP-18 reposts.
class Repost {
  /// Kind of a repost of a text note.
  static const int kKind = 6;

  /// Kind of a repost of any other event.
  static const int kGenericKind = 16;

  /// Longest serialized event embedded in a repost.
  static const int kMaxEmbeddedLength = 64 * 1024;

  /// Kind of a repost of [target].
  static int kindFor(Nip01Event target) =>
      target.kind == Nip01Event.kTextNodeKind ? kKind : kGenericKind;

  /// Builds the NIP-18 tags of a repost of [target].
  ///
  /// [relayHint] is the relay where [target] can be fetched, which NIP-18
  /// requires.
  ///
  /// [throws] [ArgumentError] when [publicRelayHint] rejects [relayHint].
  static List<List<String>> tagsFor(
    Nip01Event target, {
    required String relayHint,
  }) {
    final hint = publicRelayHint(relayHint);
    if (hint == null) {
      throw ArgumentError(
        "A repost needs a relay URL without a query or fragment.",
        "relayHint",
      );
    }
    final coordinate = eventCoordinate(target);

    return [
      ["e", target.id, hint, target.pubKey],
      if (coordinate != null) ["a", coordinate, hint],
      ["p", target.pubKey, hint],
      if (kindFor(target) == kGenericKind) ["k", target.kind.toString()],
    ];
  }

  /// Returns the content of a repost of [target], its JSON.
  ///
  /// Empty for a NIP-70 protected event and for one whose JSON is longer than
  /// [kMaxEmbeddedLength].
  ///
  /// [throws] [UnreferenceableEventException] when [target] is not signed, or
  /// when it can neither be embedded nor named by its coordinate.
  static String contentFor(Nip01Event target) {
    if (target.sig?.isEmpty ?? true) {
      throw UnreferenceableEventException(target.id, "it is not signed");
    }

    final isProtected = target.tags.any((tag) => tag.firstOrNull == "-");
    if (!isProtected && target.content.length <= kMaxEmbeddedLength) {
      final json = Nip01EventModel.fromEntity(target).toJsonString();
      if (json.length <= kMaxEmbeddedLength) return json;
    }
    if (EventKindClassification.isReplaceableKind(target.kind) &&
        eventCoordinate(target) == null) {
      throw UnreferenceableEventException(
        target.id,
        "its d tag is too long and it cannot be embedded",
      );
    }
    return "";
  }
}

/// NIP-18 quotes.
class Quote {
  /// Builds the tags of a text note that quotes [target].
  ///
  /// [relayHint] is a relay where [target] can be found. A URL rejected by
  /// [publicRelayHint] is treated as no hint.
  ///
  /// [throws] [ArgumentError] when one of the [mentions] is not a hex public
  /// key.
  static List<List<String>> tagsFor(
    Nip01Event target, {
    String? relayHint,
    Iterable<String> mentions = const [],
  }) {
    final hint = publicRelayHint(relayHint);
    final coordinate = eventCoordinate(target);
    final participants = ParticipantTags()
      ..add(target.pubKey, hint: hint)
      ..addMentions(mentions);

    return [
      if (coordinate != null)
        ["q", coordinate, hint ?? ""]
      else
        ["q", target.id, hint ?? "", target.pubKey],
      ...participants.toTags(),
    ];
  }
}
