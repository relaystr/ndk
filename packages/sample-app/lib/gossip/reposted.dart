import 'dart:convert';

import 'package:ndk/entities.dart';
import 'package:ndk/shared/nips/nip18/repost.dart';

final _hex = RegExp(r'^[0-9a-f]{64}$');

/// Whether [post] only passes on a text note.
bool isRepost(Nip01Event post) => post.kind == Repost.kKind;

/// The text note [repost] names, null if it names none.
String? repostedId(Nip01Event repost) => _firstTag(repost, 'e');

/// Who [repost] says wrote it, null if it does not say.
String? repostedAuthor(Nip01Event repost) => _firstTag(repost, 'p');

/// The text note embedded in [repost], null if it is not the one it names.
///
/// Who reposts can embed anything, so its signature has to be verified.
Nip01Event? embeddedIn(Nip01Event repost) {
  final content = repost.content;
  if (content.isEmpty || content.length > Repost.kMaxEmbeddedLength) {
    return null;
  }
  try {
    final json = jsonDecode(content);
    if (json is! Map) return null;
    final event = Nip01EventModel.fromJson(json);
    return event.kind == Nip01Event.kTextNodeKind &&
            event.id == repostedId(repost)
        ? event
        : null;
  } catch (_) {
    return null;
  }
}

String? _firstTag(Nip01Event event, String name) => [
  for (final tag in event.tags)
    if (tag.length > 1 && tag[0] == name && _hex.hasMatch(tag[1])) tag[1],
].firstOrNull;
