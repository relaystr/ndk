import 'package:ndk/entities.dart';
import 'package:ndk/shared/nips/nip10/reply.dart';

final _hexKey = RegExp(r'^[0-9a-f]{64}$');

/// The people [post] tags.
Set<String> taggedIn(Nip01Event post) => {
  for (final tag in post.tags)
    if (tag.length > 1 && tag[0] == 'p' && _hexKey.hasMatch(tag[1])) tag[1],
};

/// The post that [post] answers and who wrote it, as far as its tags say. Null
/// if it answers none.
({String id, String? author})? parentIn(Nip01Event post) {
  if (post.kind != Nip01Event.kTextNodeKind) return null;
  String markerOf(List<String> tag) {
    final value = tag.elementAtOrNull(3) ?? '';
    return _hexKey.hasMatch(value) ? '' : value;
  }

  final references = [
    for (final tag in post.tags)
      if (tag.length > 1 &&
          tag[0] == 'e' &&
          tag[1] != post.id &&
          _hexKey.hasMatch(tag[1]))
        tag,
  ];
  List<String>? lastMarked(String marker) =>
      references.where((tag) => markerOf(tag) == marker).lastOrNull;
  final parent = lastMarked('reply') ?? lastMarked('root') ?? lastMarked('');
  return parent == null
      ? null
      : (
          id: parent[1],
          author: parent.skip(3).take(2).where(_hexKey.hasMatch).firstOrNull,
        );
}

/// What a post says about whom a reply to it is meant for.
///
/// The reply goes to the inboxes of these people, next to the outboxes of who
/// writes it. A reaction only goes to the inboxes of [author].
class ReplyAudience {
  const ReplyAudience({
    required this.author,
    this.canReply = true,
    this.rootId,
    this.rootAuthor,
    this.tagged = const [],
    this.leftOut = const [],
    this.relayHints = const {},
    this.isGroupPost = false,
  });

  /// Reads the tags a reply to [post] would carry.
  ///
  /// [knownRootAuthor] wrote the post that started the thread, for when [post]
  /// does not say who did.
  factory ReplyAudience.of(Nip01Event post, {String? knownRootAuthor}) {
    final isGroupPost = post.tags.any((tag) => tag.firstOrNull == 'h');
    if (post.kind != Nip01Event.kTextNodeKind) {
      return ReplyAudience(
        author: post.pubKey,
        canReply: false,
        isGroupPost: isGroupPost,
      );
    }
    final tags = Reply.tagsFor(post);
    final root = tags
        .where((tag) => tag[0] == 'e' && tag[1] != post.id)
        .firstOrNull;
    final rootAuthor = root == null
        ? null
        : root.elementAtOrNull(4) ?? knownRootAuthor;
    final notified = {
      for (final tag in tags)
        if (tag[0] == 'p') tag[1],
    };
    return ReplyAudience(
      author: post.pubKey,
      rootId: root?[1],
      rootAuthor: rootAuthor,
      tagged: [
        for (final pubkey in notified)
          if (pubkey != post.pubKey && pubkey != rootAuthor) pubkey,
      ],
      leftOut: taggedIn(post).difference(notified).toList(),
      relayHints: {
        for (final tag in tags)
          if (tag.elementAtOrNull(2) case final hint? when hint.isNotEmpty)
            hint,
      },
      isGroupPost: isGroupPost,
    );
  }

  final String author;

  /// whether NDK replies to this kind of event
  final bool canReply;

  /// the post that started the thread, null for one that starts it itself
  final String? rootId;

  /// who started the thread, null if unknown
  final String? rootAuthor;

  /// the other people a reply tags
  final List<String> tagged;

  /// people the post tags but a reply does not, as there are too many
  final List<String> leftOut;

  /// relays the tags suggest
  final Set<String> relayHints;

  /// whether it belongs to a relay-based group
  final bool isGroupPost;

  bool get isRootAuthorUnknown => rootId != null && rootAuthor == null;

  /// everybody named here
  List<String> get people => {author, ?rootAuthor, ...tagged}.toList();
}
