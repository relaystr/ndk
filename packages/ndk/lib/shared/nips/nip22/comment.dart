import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';

import '../../../domain_layer/usecases/broadcast/broadcast_exceptions.dart';
import '../../helpers/event_reference.dart';
import '../../helpers/relay_hint.dart';

/// NIP-22 comments.
class Comment {
  static const int kKind = 1111;

  static final RegExp _coordinateRegex = RegExp(
    r'^([0-9]{1,5}):([0-9a-f]{64}):',
  );

  /// Builds the NIP-22 tags of a comment on [parent].
  ///
  /// [parent] is the root scope, unless it is itself a comment, whose root is
  /// then kept.
  ///
  /// [relayHint] is a relay where [parent] can be found. A URL rejected by
  /// [publicRelayHint] is treated as no hint.
  ///
  /// [throws] [ArgumentError] when one of the [mentions] is not a hex public
  /// key, and [UnreferenceableEventException] when [parent] is a comment that
  /// names no valid root.
  static List<List<String>> tagsFor(
    Nip01Event parent, {
    String? relayHint,
    Iterable<String> mentions = const [],
  }) {
    final hint = publicRelayHint(relayHint);
    final coordinate = eventCoordinate(parent);
    final participants = ParticipantTags()
      ..add(parent.pubKey, hint: hint)
      ..addMentions(mentions);

    return [
      if (parent.kind == kKind)
        ..._inheritedRoot(parent)
      else ...[
        if (coordinate != null)
          ["A", coordinate, hint ?? ""]
        else
          ["E", parent.id, hint ?? "", parent.pubKey],
        ["K", parent.kind.toString()],
        ["P", parent.pubKey, ?hint],
      ],
      if (coordinate != null) ["a", coordinate, hint ?? ""],
      ["e", parent.id, hint ?? "", parent.pubKey],
      ["k", parent.kind.toString()],
      ...participants.toTags(),
    ];
  }

  static List<List<String>> _inheritedRoot(Nip01Event comment) {
    final scope = comment.tags.map(_scopeTag).nonNulls.firstOrNull;
    if (scope == null) {
      throw UnreferenceableEventException(
        comment.id,
        "it is a comment without a valid root",
      );
    }

    final coordinate = scope[0] == "A"
        ? _coordinateRegex.firstMatch(scope[1])
        : null;
    final kind = coordinate?.group(1) ?? _firstValue(comment, "K", _isCopyable);
    if (kind == null) {
      throw UnreferenceableEventException(
        comment.id,
        "it is a comment without a root kind",
      );
    }

    final author =
        coordinate?.group(2) ??
        _firstValue(comment, "P", isHexKey) ??
        (scope[0] == "E" ? scope.elementAtOrNull(3) : null);
    return [
      scope,
      ["K", kind],
      if (author != null) ["P", author],
    ];
  }

  static List<String>? _scopeTag(List<String> tag) {
    if (tag.length < 2) return null;
    final value = tag[1];
    final hint = tag.elementAtOrNull(2) ?? "";

    switch (tag[0]) {
      case "A" when _isCopyable(value) && _coordinateRegex.hasMatch(value):
        return ["A", value, publicRelayHint(hint) ?? ""];
      case "E" when isHexKey(value):
        final author = tag.elementAtOrNull(3) ?? "";
        return [
          "E",
          value,
          publicRelayHint(hint) ?? "",
          if (isHexKey(author)) author,
        ];
      case "I" when _isCopyable(value):
        return ["I", value, if (_isCopyable(hint)) hint];
      default:
        return null;
    }
  }

  static bool _isCopyable(String value) =>
      value.isNotEmpty && value.length <= kMaxCopiedTagLength;

  static String? _firstValue(
    Nip01Event event,
    String name,
    bool Function(String value) isValid,
  ) => event.getTags(name).where(isValid).firstOrNull;
}
