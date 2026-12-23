import 'dart:async';

import 'package:ndk_core/ndk_core.dart';
import 'package:test/test.dart';

const _unreachableDifficulty = 256;

Nip01Event _event(String content, {List<List<String>> tags = const []}) =>
    Nip01Event(
      pubKey: 'a' * 64,
      kind: 1,
      tags: tags,
      content: content,
      createdAt: 1700000000,
    );

void main() {
  group('mineEvent', () {
    test('has no limit by default', () async {
      final mined = await Nip13.mineEvent(_event('run 11'), 20);

      expect(mined.tags.last, ['nonce', '1231834', '20']);
      expect(Nip13.checkDifficulty(mined.id, 20), isTrue);
      expect(Nip01Utils.isIdValid(mined), isTrue);
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('tries each nonce once, up to maxIterations', () async {
      final mined = await Nip13.mineEvent(
        _event('run 0'),
        8,
        maxIterations: 120,
      );
      expect(mined.tags.last, ['nonce', '119', '8']);

      await expectLater(
        Nip13.mineEvent(_event('run 0'), 8, maxIterations: 119),
        throwsA(
          isA<Nip13MaxIterationsException>()
              .having((e) => e.targetDifficulty, 'targetDifficulty', 8)
              .having((e) => e.maxIterations, 'maxIterations', 119),
        ),
      );
    });

    test('keeps the limit when mining takes several turns', () async {
      await expectLater(
        Nip13.mineEvent(
          _event('hello'),
          _unreachableDifficulty,
          maxIterations: 20000,
        ),
        throwsA(isA<Nip13MaxIterationsException>()),
      );
    });

    test('tries nothing when maxIterations is 0', () async {
      await expectLater(
        Nip13.mineEvent(_event('hello'), 0, maxIterations: 0),
        throwsA(isA<Nip13MaxIterationsException>()),
      );
    });

    test('replaces the nonce tag and keeps the other tags', () async {
      final mined = await Nip13.mineEvent(
        _event(
          'hello',
          tags: [
            ['nonce', '7', '1'],
            ['t', 'nostr'],
          ],
        ),
        0,
      );

      expect(mined.tags, [
        ['t', 'nostr'],
        ['nonce', '0', '0'],
      ]);
    });

    test('stops when cancelSignal completes', () async {
      await expectLater(
        Nip13.mineEvent(
          _event('hello'),
          _unreachableDifficulty,
          cancelSignal: Future<void>.delayed(const Duration(milliseconds: 50)),
        ),
        throwsA(
          isA<Nip13CancelledException>().having(
            (e) => e.targetDifficulty,
            'targetDifficulty',
            _unreachableDifficulty,
          ),
        ),
      );
    });

    test('stops when cancelSignal completes with an error', () async {
      final cancel = Completer<void>();
      final mining = Nip13.mineEvent(
        _event('hello'),
        _unreachableDifficulty,
        cancelSignal: cancel.future,
      );
      cancel.completeError(StateError('closed'));

      await expectLater(mining, throwsA(isA<Nip13CancelledException>()));
    });

    test('does not start when cancelSignal has already completed', () async {
      await expectLater(
        Nip13.mineEvent(_event('hello'), 0, cancelSignal: Future<void>.value()),
        throwsA(isA<Nip13CancelledException>()),
      );
    });

    test('leaves room for other tasks while mining', () async {
      final cancel = Completer<void>();
      final minings = [
        for (var i = 0; i < 32; i++)
          expectLater(
            Nip13.mineEvent(
              _event('run $i'),
              _unreachableDifficulty,
              cancelSignal: cancel.future,
            ),
            throwsA(isA<Nip13CancelledException>()),
          ),
      ];
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final event = _event('hello');
      final id = await Nip01Utils.calculateEventId(
        publicKey: event.pubKey,
        createdAt: event.createdAt,
        kind: event.kind,
        tags: event.tags,
        content: event.content,
      ).timeout(const Duration(seconds: 10));
      expect(id, event.id);

      cancel.complete();
      await Future.wait(minings);
    });

    test('rejects a difficulty an id cannot have', () async {
      await expectLater(
        Nip13.mineEvent(_event('hello'), 257),
        throwsA(isA<RangeError>()),
      );
      await expectLater(
        Nip13.mineEvent(_event('hello'), -1),
        throwsA(isA<RangeError>()),
      );
    });
  });
}
