import 'package:ndk/ndk.dart';
import 'package:ndk/shared/helpers/event_reference.dart';
import 'package:ndk/shared/nips/nip22/comment.dart';
import 'package:test/test.dart';

void main() {
  final bob = '1' * 64;
  final carol = '2' * 64;
  final dave = '3' * 64;
  final fileId = 'a' * 64;
  const relay = "wss://relay.example.com";

  Nip01Event event(int kind, [List<List<String>> tags = const []]) =>
      Nip01Event(pubKey: bob, kind: kind, tags: tags, content: "target");

  List<List<String>> rootOf(List<List<String>> tags) =>
      tags.takeWhile((tag) => tag.first == tag.first.toUpperCase()).toList();

  group('Comment.tagsFor', () {
    test('scopes a comment on an addressable event to its coordinate', () {
      final target = event(30023, [
        ["d", "article"],
      ]);

      expect(Comment.tagsFor(target, relayHint: relay, mentions: [dave]), [
        ["A", "30023:$bob:article", relay],
        ["K", "30023"],
        ["P", bob, relay],
        ["a", "30023:$bob:article", relay],
        ["e", target.id, relay, bob],
        ["k", "30023"],
        ["p", bob, relay],
        ["p", dave],
      ]);
    });

    test('scopes a comment on a regular event to its id', () {
      final target = event(1063);

      expect(Comment.tagsFor(target), [
        ["E", target.id, "", bob],
        ["K", "1063"],
        ["P", bob],
        ["e", target.id, "", bob],
        ["k", "1063"],
        ["p", bob],
      ]);
    });

    test('uses the id for an oversized identifier', () {
      final target = event(30023, [
        ["d", "x" * (kMaxCopiedTagLength + 1)],
      ]);

      expect(rootOf(Comment.tagsFor(target)).first, ["E", target.id, "", bob]);
    });

    test('keeps the root when replying to a comment', () {
      final parent = event(Comment.kKind, [
        ["E", fileId, "wss://root.example.com", carol],
        ["K", "1063"],
        ["P", carol],
        ["e", fileId, "", carol],
        ["k", "1063"],
        ["p", carol],
      ]);

      expect(Comment.tagsFor(parent, relayHint: relay), [
        ["E", fileId, "wss://root.example.com", carol],
        ["K", "1063"],
        ["P", carol],
        ["e", parent.id, relay, bob],
        ["k", "1111"],
        ["p", bob, relay],
      ]);
    });

    test('keeps an external root without an author', () {
      final parent = event(Comment.kKind, [
        ["I", "podcast:item:guid:1", "https://example.com/episode?id=1"],
        ["K", "podcast:item:guid"],
      ]);

      expect(rootOf(Comment.tagsFor(parent)), [
        ["I", "podcast:item:guid:1", "https://example.com/episode?id=1"],
        ["K", "podcast:item:guid"],
      ]);
    });

    test('trusts the coordinate over contradicting root tags', () {
      final parent = event(Comment.kKind, [
        ["A", "30023:$carol:article", "wss://relay.example.com/v1?token=X"],
        ["K", "1"],
        ["P", dave],
      ]);

      expect(rootOf(Comment.tagsFor(parent)), [
        ["A", "30023:$carol:article", ""],
        ["K", "30023"],
        ["P", carol],
      ]);
    });

    test('takes the root author from the scope when P is missing', () {
      final parent = event(Comment.kKind, [
        ["E", fileId, "", carol],
        ["K", "1063"],
        ["P", "npub1carol"],
      ]);

      expect(rootOf(Comment.tagsFor(parent)).last, ["P", carol]);
    });

    final oversized = "x" * (kMaxCopiedTagLength + 1);
    final malformed = <String, List<List<String>>>{
      'no tags': [],
      'empty tags': [
        [],
        ["E"],
        ["I", ""],
        ["K"],
      ],
      'malformed scopes': [
        ["E", "not-an-id"],
        ["A", "30023:not-a-key:article"],
        ["A", "article"],
        ["K", "1"],
      ],
      'oversized scopes': [
        ["I", oversized],
        ["A", "30023:$carol:$oversized"],
        ["K", "web"],
      ],
      'no root kind': [
        ["E", fileId],
      ],
      'an oversized root kind': [
        ["E", fileId],
        ["K", oversized],
      ],
    };
    for (final MapEntry(key: name, value: tags) in malformed.entries) {
      test('refuses a comment with $name', () {
        expect(
          () => Comment.tagsFor(event(Comment.kKind, tags)),
          throwsA(isA<UnreferenceableEventException>()),
        );
      });
    }

    test('rejects a malformed mention', () {
      expect(
        () => Comment.tagsFor(event(1063), mentions: ["npub1carol"]),
        throwsArgumentError,
      );
    });
  });
}
