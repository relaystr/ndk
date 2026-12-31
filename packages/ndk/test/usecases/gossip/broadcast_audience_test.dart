import 'dart:async';

import 'package:ndk/domain_layer/usecases/gossip/broadcast_audience.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk/shared/nips/nip10/reply.dart';
import 'package:ndk/shared/nips/nip18/repost.dart';
import 'package:ndk/shared/nips/nip22/comment.dart';
import 'package:ndk/shared/nips/nip25/reactions.dart';
import 'package:test/test.dart';

import 'gossip_fixtures.dart';

final _never = Completer<void>().future;

Nip01Event _event(
  int kind,
  List<List<String>> tags, {
  String pubKey = alice,
  List<String> sources = const [],
}) => Nip01Event(
  pubKey: pubKey,
  kind: kind,
  tags: tags,
  content: '',
  createdAt: 1700000000,
  // ignore: deprecated_member_use
  sources: sources,
);

void main() {
  Future<BroadcastAudience?> audienceOf(
    Nip01Event event, {
    List<Nip01Event> known = const [],
    List<Nip01Event> related = const [],
    RecipientResolver? recipientsOf,
    int maxRecipients = 50,
  }) => AudienceResolver(
    context: MemoryGossip(events: known),
    recipientsOf: recipientsOf,
    maxRecipients: maxRecipients,
  ).resolve(event, relatedEvents: related, ended: _never);

  Future<List<String>?> recipientsOf(
    Nip01Event event, {
    List<Nip01Event> known = const [],
    List<Nip01Event> related = const [],
  }) async =>
      (await audienceOf(event, known: known, related: related))?.recipients;

  test('a plain note is meant for nobody in particular', () async {
    expect(await recipientsOf(_event(1, const [])), isEmpty);
  });

  test(
    'a nested reply is meant for both authors and the participants',
    () async {
      final root = _event(1, const [], pubKey: bob);
      final parent = _event(1, Reply.tagsFor(root), pubKey: carol);
      final reply = _event(1, Reply.tagsFor(parent, mentions: [key(1)]));

      expect(await recipientsOf(reply), unorderedEquals([bob, carol, key(1)]));
    },
  );

  test('a reaction is meant for the target author only', () async {
    final target = _event(1, [
      ['p', bob],
    ], pubKey: carol);
    expect(await recipientsOf(_event(7, Reaction.tagsFor(target))), [carol]);
    expect(
      await recipientsOf(
        _event(7, [
          ['e', key(9)],
          ['p', bob],
          ['p', carol],
        ]),
      ),
      [carol],
    );
  });

  test('a reaction that only names an event is meant for its author', () async {
    final target = _event(1, const [], pubKey: carol);
    final reaction = _event(7, [
      ['e', target.id],
    ]);
    expect(await recipientsOf(reaction, known: [target]), [carol]);

    final unknown = await audienceOf(reaction);
    expect(unknown?.recipients, isEmpty);
    expect(unknown?.unresolvedReferences, {target.id});
  });

  test('reposts and quotes are meant for the quoted author', () async {
    final note = _event(1, const [], pubKey: bob);
    final article = _event(30023, const [
      ['d', 'x'],
    ], pubKey: bob);
    expect(
      await recipientsOf(
        _event(6, Repost.tagsFor(note, relayHint: 'wss://a.test')),
      ),
      [bob],
    );
    expect(await recipientsOf(_event(1, Quote.tagsFor(note))), [bob]);
    expect(
      await recipientsOf(
        _event(1, [
          ['q', '30023:$bob:x', ''],
        ]),
      ),
      [bob],
    );
    expect(
      await recipientsOf(
        _event(16, Repost.tagsFor(article, relayHint: 'wss://a.test')),
      ),
      [bob],
    );
  });

  test('a nested comment also reaches the author of the root', () async {
    final article = _event(30023, const [
      ['d', 'x'],
    ], pubKey: bob);
    final comment = _event(1111, Comment.tagsFor(article), pubKey: carol);
    final nested = _event(1111, Comment.tagsFor(comment));

    expect(await recipientsOf(nested), unorderedEquals([bob, carol]));
    expect(
      await recipientsOf(
        _event(1111, [
          ['I', 'https://example.com'],
          ['K', 'web'],
          ['P', bob],
        ]),
      ),
      [bob],
    );
  });

  test('lists and unknown kinds are data, not recipients', () async {
    for (final kind in [0, 3, 1984, 10000, 10002, 30000, 30023]) {
      expect(
        await recipientsOf(
          _event(kind, [
            ['p', bob],
          ]),
        ),
        isEmpty,
        reason: 'kind $kind',
      );
    }
  });

  test('private, ephemeral and group events stay out of gossip', () async {
    for (final kind in [4, 13, 14, 15, 444, 445, 1059, 20001, 21059, 24133]) {
      expect(
        await audienceOf(
          _event(kind, [
            ['p', bob],
          ]),
        ),
        isNull,
        reason: 'kind $kind',
      );
    }
    expect(
      await audienceOf(
        _event(1111, [
          ['h', 'group'],
          ['p', bob],
        ]),
      ),
      isNull,
    );
  });

  test('a deletion is meant for the audience of what it deletes', () async {
    final mine = _event(1, [
      ['p', bob],
    ]);
    final foreign = _event(1, [
      ['p', key(1)],
    ], pubKey: carol);
    final private = _event(4, [
      ['p', key(2)],
    ]);
    final deletion = _event(5, [
      for (final event in [mine, foreign, private]) ['e', event.id],
      ['p', key(3)],
    ]);

    expect(await recipientsOf(deletion, related: [mine, foreign, private]), [
      bob,
    ]);
    final alone = await audienceOf(deletion);
    expect(alone?.recipients, isEmpty);
    expect(alone?.unresolvedReferences, isEmpty);
  });

  test('the application can name recipients of public events', () async {
    final article = _event(30023, [
      ['p', bob],
    ]);
    Future<BroadcastAudience?> named(
      RecipientResolver resolver, [
      Nip01Event? event,
    ]) => audienceOf(event ?? article, recipientsOf: resolver);

    expect((await named((_) => [carol, 'junk', carol]))?.recipients, [carol]);
    expect((await named((_) => null))?.recipients, isEmpty);
    expect((await named((_) => throw StateError('broken')))?.recipients, []);
    expect(await named((_) => [carol], _event(4, const [])), isNull);

    Iterable<String> failsLate(Nip01Event _) sync* {
      yield carol;
      throw StateError('broken');
    }

    final note = _event(1, [
      ['p', bob],
    ]);
    expect((await named(failsLate, note))?.recipients, [bob]);
  });

  test('malformed tags are ignored', () async {
    final audience = await audienceOf(
      _event(1, [
        [],
        ['p'],
        ['p', ''],
        ['p', bob.toUpperCase()],
        ['p', 'npub1xyz'],
        ['e'],
        ['e', 'short', '', 'reply', bob],
        ['q', '::'],
        ['q', 'x:$bob:y'],
        ['p', carol],
      ]),
    );
    expect(audience?.recipients, [carol]);
    expect(audience?.unresolvedReferences, isEmpty);
  });

  test(
    'the authors of the thread come first when there are too many',
    () async {
      final audience = await audienceOf(
        _event(1, [
          for (var n = 1; n <= 3000; n++) ['p', key(n)],
          ['e', key(9000), '', 'root', bob],
          ['e', key(9001), '', 'reply', carol],
        ]),
        maxRecipients: 4,
      );
      expect(audience?.recipients, [bob, carol, key(1), key(2)]);
      expect(audience?.leftOut, hasLength(2998));
    },
  );

  test(
    'few references are looked up, and not for longer than allowed',
    () async {
      final event = _event(1, [
        for (var n = 1; n <= 500; n++) ['e', key(n)],
      ]);
      final context = MemoryGossip()..eventsHang = true;
      final ended = Completer<void>();
      final pending = AudienceResolver(
        context: context,
        maxReferences: 20,
      ).resolve(event, ended: ended.future);
      await Future<void>.delayed(Duration.zero);
      ended.complete();

      expect((await pending)?.unresolvedReferences, hasLength(500));
      expect(context.loadedIds.single, hasLength(20));
    },
  );

  test('hints come from tags and from where a known event was seen', () async {
    final parent = _event(
      1,
      const [],
      pubKey: bob,
      sources: ['wss://seen.test'],
    );
    final audience = await audienceOf(
      _event(1, [
        ['e', parent.id, 'wss://hint.test', 'root'],
      ]),
      known: [parent],
    );
    expect(audience?.hints.map((h) => (h.pubkey, h.relayUrl, h.isObserved)), [
      (bob, 'wss://hint.test', false),
      (bob, 'wss://seen.test', true),
    ]);
  });
}
