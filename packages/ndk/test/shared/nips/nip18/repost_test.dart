import 'dart:convert';

import 'package:ndk/ndk.dart';
import 'package:ndk/shared/helpers/event_reference.dart';
import 'package:ndk/shared/nips/nip18/repost.dart';
import 'package:test/test.dart';

void main() {
  final bob = '1' * 64;
  final carol = '2' * 64;
  const relay = "wss://relay.example.com";

  Nip01Event event({
    int kind = 1,
    List<List<String>> tags = const [],
    String content = "target",
    String? sig = "signature",
  }) => Nip01Event(
    pubKey: bob,
    kind: kind,
    tags: tags,
    content: content,
    sig: sig,
    sources: const ["wss://private.example.com/SECRET"],
  );

  Nip01Event oversizedAddress({List<List<String>> tags = const []}) => event(
    kind: 30023,
    tags: [
      ["d", "x" * (kMaxCopiedTagLength + 1)],
      ...tags,
    ],
  );

  final throwsUnreferenceable = throwsA(isA<UnreferenceableEventException>());

  group('Repost', () {
    test('of a text note is kind 6', () {
      final target = event();

      expect(Repost.kindFor(target), 6);
      expect(Repost.tagsFor(target, relayHint: "$relay/"), [
        ["e", target.id, relay, bob],
        ["p", bob, relay],
      ]);
    });

    test('of an addressable event is kind 16 with its coordinate', () {
      final target = event(
        kind: 30023,
        tags: [
          ["d", "article"],
        ],
      );

      expect(Repost.kindFor(target), 16);
      expect(Repost.tagsFor(target, relayHint: relay), [
        ["e", target.id, relay, bob],
        ["a", "30023:$bob:article", relay],
        ["p", bob, relay],
        ["k", "30023"],
      ]);
    });

    test('names a replaceable event with an empty identifier', () {
      expect(
        Repost.tagsFor(event(kind: 10002), relayHint: relay),
        contains(equals(["a", "10002:$bob:", relay])),
      );
    });

    for (final hint in ["", "not a relay", "$relay/v1?token=SECRET"]) {
      test('needs a publishable relay URL, not "$hint"', () {
        expect(
          () => Repost.tagsFor(event(), relayHint: hint),
          throwsA(
            isA<ArgumentError>().having(
              (error) => error.toString(),
              'message',
              isNot(contains("SECRET")),
            ),
          ),
        );
      });
    }

    test('embeds the signed event without its sources', () {
      final target = event();
      final content = Repost.contentFor(target);

      expect(jsonDecode(content), {
        'id': target.id,
        'pubkey': bob,
        'created_at': target.createdAt,
        'kind': 1,
        'tags': <dynamic>[],
        'content': "target",
        'sig': "signature",
      });
    });

    test('leaves protected and oversized events out of the content', () {
      expect(
        Repost.contentFor(
          event(
            tags: [
              ["-"],
            ],
          ),
        ),
        isEmpty,
      );
      expect(
        Repost.contentFor(event(content: "x" * Repost.kMaxEmbeddedLength)),
        isEmpty,
      );
      expect(
        Repost.contentFor(
          event(
            tags: [
              ["t", "x" * Repost.kMaxEmbeddedLength],
            ],
          ),
        ),
        isEmpty,
      );
    });

    test('refuses an unsigned event', () {
      expect(() => Repost.contentFor(event(sig: null)), throwsUnreferenceable);
      expect(() => Repost.contentFor(event(sig: "")), throwsUnreferenceable);
    });

    test('needs the content when the coordinate is left out', () {
      final target = oversizedAddress();

      expect(
        Repost.tagsFor(
          target,
          relayHint: relay,
        ).where((tag) => tag.first == "a"),
        isEmpty,
      );
      expect(Repost.contentFor(target), isNotEmpty);
      expect(
        () => Repost.contentFor(
          oversizedAddress(
            tags: [
              ["-"],
            ],
          ),
        ),
        throwsUnreferenceable,
      );
    });
  });

  group('Quote.tagsFor', () {
    test('names a regular event by id and author', () {
      final target = event();

      expect(Quote.tagsFor(target, relayHint: relay, mentions: [carol, bob]), [
        ["q", target.id, relay, bob],
        ["p", bob, relay],
        ["p", carol],
      ]);
    });

    test('names an addressable event by coordinate', () {
      final target = event(
        kind: 30023,
        tags: [
          ["d", "article"],
        ],
      );

      expect(Quote.tagsFor(target).first, ["q", "30023:$bob:article", ""]);
    });

    test('falls back to the id for an oversized identifier', () {
      final target = oversizedAddress();

      expect(Quote.tagsFor(target).first, ["q", target.id, "", bob]);
    });

    test('drops an unsafe hint and rejects a malformed mention', () {
      final target = event();

      expect(Quote.tagsFor(target, relayHint: "$relay/v1?token=SECRET"), [
        ["q", target.id, "", bob],
        ["p", bob],
      ]);
      expect(
        () => Quote.tagsFor(target, mentions: ["npub1carol"]),
        throwsArgumentError,
      );
    });
  });
}
