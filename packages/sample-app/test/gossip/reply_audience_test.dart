import 'package:flutter_test/flutter_test.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_demo/gossip/reply_audience.dart';

String _key(int seed) => seed.toRadixString(16).padLeft(64, '0');

Nip01Event _post(List<List<String>> tags, {int kind = 1}) =>
    Nip01Event(pubKey: _key(1), kind: kind, tags: tags, content: 'post');

void main() {
  test('a post without tags only names its author', () {
    final audience = ReplyAudience.of(_post(const []));

    expect(audience.people, [_key(1)]);
    expect(audience.rootId, isNull);
    expect(audience.isRootAuthorUnknown, isFalse);
  });

  test('tells the thread starter from others tagged', () {
    final audience = ReplyAudience.of(
      _post([
        ['e', _key(100), 'wss://hint.example.com', 'root', _key(2)],
        ['p', _key(2)],
        ['p', _key(3)],
        ['p', _key(1)],
        ['p', 'not a key'],
        ['p'],
        const [],
      ]),
    );

    expect(audience.rootId, _key(100));
    expect(audience.rootAuthor, _key(2));
    expect(audience.tagged, [_key(3)]);
    expect(audience.people, [_key(1), _key(2), _key(3)]);
    expect(audience.relayHints.single, contains('hint.example.com'));
  });

  test('uses a known thread starter only when the post names none', () {
    List<List<String>> root([String? author]) => [
      ['e', _key(100), '', 'root', ?author],
    ];

    expect(ReplyAudience.of(_post(root())).isRootAuthorUnknown, isTrue);
    expect(
      ReplyAudience.of(_post(root()), knownRootAuthor: _key(5)).rootAuthor,
      _key(5),
    );
    expect(
      ReplyAudience.of(
        _post(root(_key(2))),
        knownRootAuthor: _key(5),
      ).rootAuthor,
      _key(2),
    );
  });

  test('counts who is left out of a crowded reply', () {
    final audience = ReplyAudience.of(
      _post([
        for (var i = 2; i < 42; i++) ['p', _key(i)],
      ]),
    );

    expect(audience.people, hasLength(32));
    expect(audience.leftOut, [for (var i = 33; i < 42; i++) _key(i)]);
  });

  test('other kinds get a reaction for the author', () {
    final audience = ReplyAudience.of(
      _post([
        ['p', _key(2)],
        ['h', 'group'],
      ], kind: 30023),
    );

    expect(audience.canReply, isFalse);
    expect(audience.people, [_key(1)]);
    expect(audience.isGroupPost, isTrue);
  });

  test('lists whom a post tags, whatever its kind', () {
    final tags = [
      ['p', _key(3)],
      ['p', _key(2), 'wss://hint.example.com'],
      ['p', _key(3)],
      ['p', 'not a key'],
      ['p'],
      const <String>[],
      ['e', _key(100)],
    ];

    expect(taggedIn(_post(tags)), [_key(3), _key(2)]);
    expect(taggedIn(_post(tags, kind: 30023)), [_key(3), _key(2)]);
  });

  test('finds the post that is answered', () {
    final [a, b, c, author] = [
      for (final digit in ['a', 'b', 'c', 'd']) digit * 64,
    ];
    ({String id, String? author})? parentOf(
      List<List<String>> tags, {
      int kind = 1,
    }) => parentIn(
      Nip01Event(pubKey: author, kind: kind, tags: tags, content: ''),
    );

    expect(
      parentOf([
        ['e', a, '', 'root'],
        ['e', b, '', 'reply', author],
        ['e', c, '', 'mention'],
      ]),
      (id: b, author: author),
    );
    expect(
      parentOf([
        ['e', a, '', 'root'],
        ['e', b, '', 'mention'],
      ]),
      (id: a, author: null),
    );
    expect(
      parentOf([
        ['e', a],
        ['e', b, '', author],
      ]),
      (id: b, author: author),
    );
    for (final tags in [
      <List<String>>[],
      [
        ['e'],
        ['e', 'x'],
        ['e', a, '', 'mention'],
        ['q', b],
      ],
    ]) {
      expect(parentOf(tags), isNull);
    }
    expect(
      parentOf([
        ['e', a],
      ], kind: 6),
      isNull,
    );
  });
}
