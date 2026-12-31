import 'dart:async';

import 'package:ndk/domain_layer/usecases/gossip/keyed_filter.dart';
import 'package:ndk/entities.dart';
import 'package:test/test.dart';

import 'gossip_fixtures.dart';

final _never = Completer<void>().future;

void main() {
  Future<KeyedFilter> split(
    Filter filter, {
    List<Nip01Event> known = const [],
  }) => KeyedFilter.of(
    filter,
    knownEvents: MemoryGossip(events: known),
    ended: _never,
  );

  List<Map<String, dynamic>> maps(List<Filter> filters) => [
    for (final filter in filters) filter.toMap(),
  ];

  test('authors are found on their outboxes', () async {
    final filter = Filter(
      authors: [alice, bob, 'junk'],
      kinds: [1],
      tTags: ['nostr'],
      search: 'x',
      since: 1,
      until: 2,
      limit: 3,
    );
    final keyed = await split(filter);

    expect(keyed.direction, RelayDirection.outbox);
    expect(keyed.pubkeys, [alice, bob]);
    expect(maps(keyed.forPubkeys([bob])), [
      {
        ...filter.toMap(),
        'authors': [bob],
      },
    ]);
    expect(maps(keyed.rest), [
      {
        ...filter.toMap(),
        'authors': ['junk'],
      },
    ]);
    expect(keyed.forPubkeys([carol]), isEmpty);
  });

  test(
    'mentions are found on inboxes, authors decide when both are asked for',
    () async {
      final mentions = await split(Filter(pTags: [alice, bob], kinds: [7]));
      expect(mentions.direction, RelayDirection.inbox);
      expect(maps(mentions.forPubkeys([alice])), [
        {
          'kinds': [7],
          '#p': [alice],
        },
      ]);

      final both = await split(Filter(authors: [carol], pTags: [alice, bob]));
      expect(both.direction, RelayDirection.outbox);
      expect(maps(both.forPubkeys([carol])), [
        {
          'authors': [carol],
          '#p': [alice, bob],
        },
      ]);
    },
  );

  test('replies are found on the inboxes of the author replied to', () async {
    final notes = [
      for (final n in [1, 2])
        Nip01Event(pubKey: bob, kind: 1, tags: const [], content: 'note $n'),
    ];
    final ids = [for (final note in notes) note.id];
    final keyed = await split(
      Filter(eTags: [...ids, key(9)], kinds: [1]),
      known: notes,
    );
    expect(keyed.direction, RelayDirection.inbox);
    expect(maps(keyed.forPubkeys([bob])), [
      {
        'kinds': [1],
        '#e': ids,
      },
    ]);
    expect(maps(keyed.rest), [
      {
        'kinds': [1],
        '#e': [key(9)],
      },
    ]);

    final comments = await split(
      Filter(
        tags: {
          'A': ['30023:$carol:x'],
        },
      ),
    );
    expect(comments.pubkeys, [carol]);
    expect(comments.rest, isEmpty);
  });

  test('what names no user stays whole', () async {
    for (final filter in [
      Filter(ids: [key(1)]),
      Filter(kinds: [1], limit: 5),
      Filter(search: 'x'),
      Filter(
        kinds: [9],
        authors: [alice],
        tags: {
          'h': ['group'],
        },
      ),
      Filter(kinds: [4, 1059], pTags: [alice]),
      Filter(authors: [], kinds: [1]),
    ]) {
      final keyed = await split(filter);
      expect(keyed.pubkeys, isEmpty);
      expect(maps(keyed.rest), [filter.toMap()]);
    }
  });

  test('private kinds are taken out of a mixed filter', () async {
    final keyed = await split(Filter(kinds: [1, 4], pTags: [alice]));
    expect(maps(keyed.forPubkeys([alice])), [
      {
        'kinds': [1],
        '#p': [alice],
      },
    ]);
    expect(maps(keyed.rest), [
      {
        'kinds': [4],
        '#p': [alice],
      },
    ]);
  });

  test('long lists are sliced', () async {
    final keyed = await split(
      Filter(authors: [for (var n = 1; n <= 250; n++) key(n)]),
    );
    expect(
      keyed.forPubkeys(keyed.pubkeys).map((filter) => filter.authors?.length),
      [100, 100, 50],
    );
  });
}
