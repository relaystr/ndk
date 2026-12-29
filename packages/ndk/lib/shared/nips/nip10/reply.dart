import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';

import '../../helpers/event_reference.dart';
import '../../helpers/relay_hint.dart';

/// NIP-10 replies between text notes.
class Reply {
  /// Most `p` tags a reply carries before the ones its parent lists are left
  /// out.
  static const int kMaxParticipants = 32;

  /// Builds the NIP-10 tags of a reply to the text note [parent].
  ///
  /// Names the thread root and the parent, then the authors of both, the
  /// [mentions] and the participants [parent] lists. Only the last group is
  /// cut to stay within [kMaxParticipants].
  ///
  /// [relayHint] is a relay where [parent] can be found. A URL rejected by
  /// [publicRelayHint] is treated as no hint.
  ///
  /// [throws] [ArgumentError] when [parent] is not a text note or one of the
  /// [mentions] is not a hex public key.
  static List<List<String>> tagsFor(
    Nip01Event parent, {
    String? relayHint,
    Iterable<String> mentions = const [],
  }) {
    if (parent.kind != Nip01Event.kTextNodeKind) {
      throw ArgumentError.value(
        parent.kind,
        "kind",
        "NIP-10 replies only answer text notes, use a NIP-22 comment",
      );
    }

    final hint = publicRelayHint(relayHint);
    final root = _ThreadRoot.of(parent);
    final rootAuthor = root?.author;

    final participants = ParticipantTags()..add(parent.pubKey, hint: hint);
    if (rootAuthor != null) participants.add(rootAuthor);
    participants.addMentions(mentions);
    for (final tag in parent.tags) {
      if (participants.length >= kMaxParticipants) break;
      if (tag.length > 1 && tag[0] == "p" && isHexKey(tag[1])) {
        participants.add(tag[1], hint: publicRelayHint(tag.elementAtOrNull(2)));
      }
    }

    return [
      if (root != null) ["e", root.id, root.hint ?? "", "root", ?rootAuthor],
      [
        "e",
        parent.id,
        hint ?? "",
        root == null ? "root" : "reply",
        parent.pubKey,
      ],
      ...participants.toTags(),
    ];
  }
}

class _ThreadRoot {
  final String id;
  final String? hint;
  final String? author;

  const _ThreadRoot(this.id, this.hint, this.author);

  static _ThreadRoot? of(Nip01Event note) {
    final references = note.tags.where(
      (tag) =>
          tag.length > 1 &&
          tag[0] == "e" &&
          isHexKey(tag[1]) &&
          tag[1] != note.id,
    );
    final tag =
        references.where((tag) => _marker(tag) == "root").firstOrNull ??
        references.where((tag) => _marker(tag) == "reply").firstOrNull ??
        references.where((tag) => _marker(tag).isEmpty).firstOrNull;
    if (tag == null) return null;

    return _ThreadRoot(
      tag[1],
      publicRelayHint(tag.elementAtOrNull(2)),
      tag.skip(3).take(2).where(isHexKey).firstOrNull,
    );
  }

  static String _marker(List<String> tag) {
    final value = tag.elementAtOrNull(3) ?? "";
    return isHexKey(value) ? "" : value;
  }
}
