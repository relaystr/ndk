import 'dart:async';

/// Answers every input of [inputs] with [answer], one after the other.
///
/// The future given to [answer] completes once nobody listens any more, which
/// also ends the stream without waiting for a pending answer.
Stream<O> answerEach<I, O>(
  Stream<I> inputs,
  Future<O> Function(I input, Future<void> cancelled) answer,
) {
  final cancelled = Completer<void>();
  final controller = StreamController<O>();
  StreamSubscription<O>? answers;
  controller
    ..onListen = () {
      answers = inputs
          .asyncMap((input) => answer(input, cancelled.future))
          .listen(
            controller.add,
            onError: controller.addError,
            onDone: controller.close,
          );
    }
    ..onCancel = () {
      cancelled.complete();
      answers?.cancel().ignore();
    };
  return controller.stream;
}

/// Runs [lookup] with a future that completes after [limit], or as soon as
/// [cancelled] does.
Future<T> withinLimit<T>(
  Duration limit,
  Future<void> cancelled,
  Future<T> Function(Future<void> ended) lookup,
) async {
  final ended = Completer<void>();
  void end() {
    if (!ended.isCompleted) ended.complete();
  }

  final timer = Timer(limit, end);
  cancelled.then((_) => end(), onError: (_, _) => end()).ignore();
  try {
    return await lookup(ended.future);
  } finally {
    timer.cancel();
  }
}

/// [limit], or half of [total] when that is less, so that a lookup leaves time
/// for what comes after it.
Duration lookupLimit(Duration limit, Duration? total) =>
    total == null || total ~/ 2 > limit ? limit : total ~/ 2;
