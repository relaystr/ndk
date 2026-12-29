import 'dart:async';

import 'package:ndk_core/shared/isolates/isolate_manager_stub.dart';
import 'package:test/test.dart';

void _emitTwice(int value, void Function(int) emit) {
  emit(value);
  emit(value + 1);
}

Future<void> _emitTwiceLater(int value, void Function(int) emit) async {
  await Future<void>.delayed(Duration.zero);
  emit(value);
  await Future<void>.delayed(Duration.zero);
  emit(value + 1);
}

void _emitNothing(int _, void Function(int) emit) {}

void _emitThenThrow(int value, void Function(int) emit) {
  emit(value);
  throw const FormatException('boom');
}

Future<void> _emitThenThrowLater(int value, void Function(int) emit) async {
  emit(value);
  await Future<void>.delayed(Duration.zero);
  throw const FormatException('boom');
}

Future<int> _emitThenFailWithTypedFuture(
  int value,
  void Function(int) emit,
) async {
  emit(value);
  throw const FormatException('boom');
}

void main() {
  final manager = IsolateManager.instance;

  group('runInComputeIsolateStream on the web', () {
    test('emits the progress of a synchronous task', () async {
      await expectLater(
        manager.runInComputeIsolateStream(_emitTwice, 1),
        emitsInOrder([1, 2, emitsDone]),
      );
    });

    test('emits the progress of an asynchronous task', () async {
      await expectLater(
        manager.runInComputeIsolateStream(_emitTwiceLater, 1),
        emitsInOrder([1, 2, emitsDone]),
      );
    });

    test('closes when the task emits nothing', () async {
      await expectLater(
        manager.runInComputeIsolateStream(_emitNothing, 1),
        emitsDone,
      );
    });

    for (final MapEntry(key: name, value: task)
        in <String, StreamComputeTask<int, int>>{
          'a synchronous task': _emitThenThrow,
          'an asynchronous task': _emitThenThrowLater,
          'a task that returns a typed future': _emitThenFailWithTypedFuture,
        }.entries) {
      test('emits the error of $name after its progress', () async {
        await expectLater(
          manager.runInComputeIsolateStream(task, 1),
          emitsInOrder([1, emitsError(isFormatException), emitsDone]),
        );
      });
    }

    test('emits progress while the task is still running', () async {
      final gate = Completer<void>();
      final progress = StreamIterator(
        manager.runInComputeIsolateStream<int, int>((value, emit) async {
          emit(value);
          await gate.future;
          emit(value + 1);
        }, 1),
      );

      expect(await progress.moveNext(), isTrue);
      expect(progress.current, 1);

      gate.complete();
      expect(await progress.moveNext(), isTrue);
      expect(progress.current, 2);
      expect(await progress.moveNext(), isFalse);
    });

    test('lets the task finish after the listener cancels', () async {
      final gate = Completer<void>();
      final finished = Completer<void>();
      final first = await manager.runInComputeIsolateStream<int, int>((
        value,
        emit,
      ) async {
        emit(value);
        await gate.future;
        emit(value + 1);
        finished.complete();
      }, 1).first;

      expect(first, 1);
      gate.complete();
      await finished.future;
    });
  });
}
