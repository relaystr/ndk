import 'package:ndk/ndk.dart';
import 'package:ndk/shared/nips/nip10/reply.dart';
import 'package:test/test.dart';

String hex(int seed) => seed.toRadixString(16).padLeft(64, '0');

void main() {
  final bob = hex(1);
  final carol = hex(2);
  final dave = hex(3);
  final rootId = hex(100);
  final otherId = hex(101);
  const relay = "wss://relay.example.com";

  Nip01Event note({List<List<String>> tags = const [], int kind = 1}) =>
      Nip01Event(pubKey: bob, kind: kind, tags: tags, content: "note");

  List<List<String>> named(List<List<String>> tags, String name) =>
      tags.where((tag) => tag.first == name).toList();

  group('Reply.tagsFor', () {
    test('marks the parent as root for a direct reply', () {
      final parent = note();

      expect(Reply.tagsFor(parent, relayHint: relay), [
        ["e", parent.id, relay, "root", bob],
        ["p", bob, relay],
      ]);
    });

    test('keeps the root and marks the parent for a nested reply', () {
      final parent = note(
        tags: [
          ["e", otherId, "", "reply", dave],
          ["e", rootId, "wss://root.example.com", "root", carol],
          ["p", dave],
        ],
      );

      expect(Reply.tagsFor(parent, relayHint: relay), [
        ["e", rootId, "wss://root.example.com", "root", carol],
        ["e", parent.id, relay, "reply", bob],
        ["p", bob, relay],
        ["p", carol],
        ["p", dave],
      ]);
    });

    final roots = <String, (List<List<String>>, String?)>{
      'one positional tag': (
        [
          ["e", rootId],
        ],
        rootId,
      ),
      'the first of several positional tags': (
        [
          ["e", rootId, ""],
          ["e", otherId, ""],
        ],
        rootId,
      ),
      'a positional tag carrying an author': (
        [
          ["e", rootId, "", carol],
        ],
        rootId,
      ),
      'a lone reply marker': (
        [
          ["e", rootId, "", "reply"],
        ],
        rootId,
      ),
      'a marker over an earlier positional tag': (
        [
          ["e", otherId],
          ["e", rootId, "", "root"],
        ],
        rootId,
      ),
      'no root from a mention': (
        [
          ["e", otherId, "", "mention"],
        ],
        null,
      ),
      'no root from malformed tags': (
        [
          ["e"],
          <String>[],
          ["e", "not-an-id", "", "root"],
          ["e", "A" * 64, "", "root"],
        ],
        null,
      ),
    };
    for (final MapEntry(key: name, value: (tags, expected)) in roots.entries) {
      test('reads $name', () {
        final parent = note(tags: tags);
        final references = named(Reply.tagsFor(parent), "e");

        expect(references.map((tag) => (tag[1], tag[3])), [
          if (expected != null) (expected, "root"),
          (parent.id, expected == null ? "root" : "reply"),
        ]);
      });
    }

    test('notifies a root author known from a positional tag', () {
      final parent = note(
        tags: [
          ["e", rootId, "", carol],
        ],
      );

      expect(named(Reply.tagsFor(parent), "p"), [
        ["p", bob],
        ["p", carol],
      ]);
    });

    test('deduplicates participants and puts mentions before inherited', () {
      final parent = note(
        tags: [
          ["p", bob],
          ["p", carol, "wss://carol.example.com"],
          ["p", carol],
        ],
      );

      expect(named(Reply.tagsFor(parent, mentions: [dave, dave]), "p"), [
        ["p", bob],
        ["p", dave],
        ["p", carol, "wss://carol.example.com"],
      ]);
    });

    test('drops unsafe hints and malformed participants of the parent', () {
      final parent = note(
        tags: [
          ["e", rootId, "wss://root.example.com/v1?token=SECRET", "root"],
          ["p", carol, "wss://carol.example.com/v1#SECRET"],
          ["p"],
          ["p", "npub1carol"],
          ["p", "x" * 100000],
        ],
      );

      expect(
        Reply.tagsFor(
          parent,
          relayHint: "wss://relay.example.com/v1?token=SECRET",
        ),
        [
          ["e", rootId, "", "root"],
          ["e", parent.id, "", "reply", bob],
          ["p", bob],
          ["p", carol],
        ],
      );
    });

    test('caps inherited participants and keeps the ones that matter', () {
      final crowd = [for (var i = 0; i < 5000; i++) hex(1000 + i)];
      final parent = note(
        tags: [
          for (final pubkey in crowd) ["p", pubkey],
          ["e", rootId, "", "root", carol],
        ],
      );

      final participants = named(
        Reply.tagsFor(parent, mentions: [dave]),
        "p",
      ).map((tag) => tag[1]);

      expect(participants, hasLength(Reply.kMaxParticipants));
      expect(participants, [
        bob,
        carol,
        dave,
        ...crowd.take(Reply.kMaxParticipants - 3),
      ]);
    });

    test('never cuts mentions of the caller', () {
      final mentions = [for (var i = 0; i < 40; i++) hex(1000 + i)];
      final parent = note(
        tags: [
          ["p", dave],
        ],
      );

      expect(
        named(
          Reply.tagsFor(parent, mentions: mentions),
          "p",
        ).map((tag) => tag[1]),
        [bob, ...mentions],
      );
    });

    test('rejects other kinds and malformed mentions', () {
      expect(() => Reply.tagsFor(note(kind: 30023)), throwsArgumentError);
      expect(
        () => Reply.tagsFor(note(), mentions: ["npub1carol"]),
        throwsArgumentError,
      );
    });
  });
}
