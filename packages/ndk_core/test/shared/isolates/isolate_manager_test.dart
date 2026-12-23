import 'dart:async';

import 'package:ndk_core/shared/isolates/isolate_manager.dart';
import 'package:test/test.dart';

class _CustomException implements Exception {
  final String message;
  final int code;

  const _CustomException(this.message, this.code);
}

class _UnsendableException implements Exception {
  final finalizer = Finalizer<int>((_) {});

  @override
  String toString() => 'unsendable boom';
}

int _double(int value) => value * 2;

int _throwFormatException(int _) => throw const FormatException('boom');

int _throwCustomException(int code) => throw _CustomException('boom', code);

int _throwArgumentError(int value) =>
    throw ArgumentError.value(value, 'value', 'boom');

int _throwUnsendable(int _) => throw _UnsendableException();

Finalizer<int> _returnUnsendable(int _) => Finalizer<int>((_) {});

Map<String, String> _returnErrorMap(String error) => {'error': error};

void _emitThenThrowFormatException(int value, void Function(int) emit) {
  emit(value);
  throw const FormatException('boom');
}

Future<void> _emitThenThrowLater(int value, void Function(int) emit) async {
  emit(value);
  await Future<void>.delayed(Duration.zero);
  throw _CustomException('boom', value);
}

void _emitThenThrowUnsendable(int value, void Function(int) emit) {
  emit(value);
  throw _UnsendableException();
}

void _emitErrorMap(String error, void Function(Map<String, String>) emit) =>
    emit({'error': error});

Future<(Object, StackTrace)> _failureOf(Future<Object?> future) async {
  try {
    await future;
  } catch (error, stackTrace) {
    return (error, stackTrace);
  }
  fail('The task did not fail');
}

void main() {
  final manager = IsolateManager.instance;

  final runners = <String, Future<R> Function<Q, R>(R Function(Q), Q)>{
    'runInComputeIsolate': manager.runInComputeIsolate,
    'runInEncodingIsolate': manager.runInEncodingIsolate,
  };

  for (final MapEntry(key: name, value: run) in runners.entries) {
    group(name, () {
      test('returns the result of the task', () async {
        expect(await run(_double, 21), 42);
      });

      test('keeps the type of an exception', () async {
        await expectLater(
          run(_throwFormatException, 1),
          throwsA(
            isA<FormatException>().having((e) => e.message, 'message', 'boom'),
          ),
        );
      });

      test('keeps the fields of a custom exception', () async {
        await expectLater(
          run(_throwCustomException, 7),
          throwsA(
            isA<_CustomException>()
                .having((e) => e.message, 'message', 'boom')
                .having((e) => e.code, 'code', 7),
          ),
        );
      });

      test('keeps the type of an error', () async {
        await expectLater(
          run(_throwArgumentError, 7),
          throwsA(
            isA<ArgumentError>()
                .having((e) => e.name, 'name', 'value')
                .having((e) => e.invalidValue, 'invalidValue', 7),
          ),
        );
      });

      test('keeps the stack trace of the task', () async {
        final (_, stackTrace) = await _failureOf(run(_throwFormatException, 1));

        expect(stackTrace.toString(), contains('_throwFormatException'));
      });

      test('describes an error that cannot be sent', () async {
        final (error, stackTrace) = await _failureOf(run(_throwUnsendable, 1));

        expect(error, isA<Error>());
        expect(error.toString(), 'unsendable boom');
        expect(stackTrace.toString(), contains('_throwUnsendable'));
      }, testOn: 'vm');

      test('fails when the result cannot be sent', () async {
        await expectLater(run(_returnUnsendable, 1), throwsArgumentError);
      }, testOn: 'vm');

      test('returns a map with an error key as a result', () async {
        expect(await run(_returnErrorMap, 'boom'), {'error': 'boom'});
      });

      test('runs other tasks after a failure', () async {
        for (var i = 0; i < 40; i++) {
          await _failureOf(run(_throwFormatException, i));
        }

        expect(await run(_double, 21), 42);
      });
    });
  }

  group('runInComputeIsolateStream', () {
    test('keeps the type of an exception after the progress', () async {
      await expectLater(
        manager.runInComputeIsolateStream(_emitThenThrowFormatException, 1),
        emitsInOrder([1, emitsError(isFormatException), emitsDone]),
      );
    });

    test('keeps the fields of an exception thrown later', () async {
      await expectLater(
        manager.runInComputeIsolateStream(_emitThenThrowLater, 7),
        emitsInOrder([
          7,
          emitsError(isA<_CustomException>().having((e) => e.code, 'code', 7)),
          emitsDone,
        ]),
      );
    });

    test('keeps the stack trace of the task', () async {
      final (_, stackTrace) = await _failureOf(
        manager
            .runInComputeIsolateStream(_emitThenThrowFormatException, 1)
            .drain<void>(),
      );

      expect(stackTrace.toString(), contains('_emitThenThrowFormatException'));
    });

    test('describes an error that cannot be sent', () async {
      final (error, stackTrace) = await _failureOf(
        manager
            .runInComputeIsolateStream(_emitThenThrowUnsendable, 1)
            .drain<void>(),
      );

      expect(error, isA<Error>());
      expect(error.toString(), 'unsendable boom');
      expect(stackTrace.toString(), contains('_emitThenThrowUnsendable'));
    });

    test('emits a map with an error key as progress', () async {
      await expectLater(
        manager.runInComputeIsolateStream(_emitErrorMap, 'boom'),
        emitsInOrder([
          {'error': 'boom'},
          emitsDone,
        ]),
      );
    });
  }, testOn: 'vm');
}
