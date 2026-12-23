import '../../../domain_layer/entities/nip_01_event.dart';
import '../../isolates/isolate_manager.dart';
import 'nip13_exceptions.dart';

class _MiningParams {
  final Nip01Event event;
  final int targetDifficulty;
  final int firstNonce;
  final int? maxIterations;

  _MiningParams({
    required this.event,
    required this.targetDifficulty,
    required this.firstNonce,
    required this.maxIterations,
  });
}

class _MiningTurn {
  final Nip01Event? minedEvent;
  final int nextNonce;

  _MiningTurn({this.minedEvent, required this.nextNonce});
}

class Nip13 {
  static const int _idBits = 256;
  static const Duration _maxBusy = Duration(milliseconds: 10);

  static int countLeadingZeroBits(String hex) {
    int count = 0;
    for (int i = 0; i < hex.length; i++) {
      int nibble = int.parse(hex[i], radix: 16);
      if (nibble == 0) {
        count += 4;
      } else {
        count += (nibble & 8) == 0 ? 1 : 0;
        count += (nibble & 12) == 0 ? 1 : 0;
        count += (nibble & 14) == 0 ? 1 : 0;
        break;
      }
    }
    return count;
  }

  static int getDifficulty(String eventId) {
    return countLeadingZeroBits(eventId);
  }

  static bool checkDifficulty(String eventId, int targetDifficulty) {
    return getDifficulty(eventId) >= targetDifficulty;
  }

  /// Returns a copy of [event] with a `nonce` tag that brings its id to
  /// [targetDifficulty] leading zero bits, from 0 to 256. The copy is unsigned.
  ///
  /// Each extra bit doubles the work: difficulty d takes 2^d attempts on
  /// average. Mining goes on until it succeeds, unless [maxIterations] limits
  /// the number of attempts or [cancelSignal] completes.
  ///
  /// Throws a [Nip13MaxIterationsException] once [maxIterations] attempts have
  /// failed, and a [Nip13CancelledException] when [cancelSignal] completes
  /// first.
  static Future<Nip01Event> mineEvent(
    Nip01Event event,
    int targetDifficulty, {
    int? maxIterations,
    Future<void>? cancelSignal,
  }) async {
    RangeError.checkValueInInterval(
      targetDifficulty,
      0,
      _idBits,
      'targetDifficulty',
    );

    var cancelled = false;
    cancelSignal?.then(
      (_) => cancelled = true,
      onError: (_) => cancelled = true,
    );

    final isolateManager = IsolateManager.instance;
    var nonce = 0;

    while (maxIterations == null || nonce < maxIterations) {
      await Future<void>.delayed(Duration.zero);
      if (cancelled) throw Nip13CancelledException(targetDifficulty);

      final turn = await isolateManager
          .runInComputeIsolate<_MiningParams, _MiningTurn>(
            _mineForOneTurn,
            _MiningParams(
              event: event,
              targetDifficulty: targetDifficulty,
              firstNonce: nonce,
              maxIterations: maxIterations,
            ),
          );

      final minedEvent = turn.minedEvent;
      if (minedEvent != null) return minedEvent;
      nonce = turn.nextNonce;
    }

    throw Nip13MaxIterationsException(
      targetDifficulty: targetDifficulty,
      maxIterations: maxIterations,
    );
  }

  static _MiningTurn _mineForOneTurn(_MiningParams params) {
    final sinceStart = Stopwatch()..start();
    final maxIterations = params.maxIterations;
    final otherTags = [
      for (final tag in params.event.tags)
        if (tag.isEmpty || tag[0] != 'nonce') tag,
    ];

    var nonce = params.firstNonce;
    do {
      final candidate = Nip01Event(
        pubKey: params.event.pubKey,
        kind: params.event.kind,
        tags: [
          ...otherTags,
          ['nonce', nonce.toString(), params.targetDifficulty.toString()],
        ],
        content: params.event.content,
        createdAt: params.event.createdAt,
      );
      nonce++;

      if (checkDifficulty(candidate.id, params.targetDifficulty)) {
        return _MiningTurn(minedEvent: candidate, nextNonce: nonce);
      }
    } while (sinceStart.elapsed < _maxBusy &&
        (maxIterations == null || nonce < maxIterations));

    return _MiningTurn(nextNonce: nonce);
  }

  static int? getTargetDifficultyFromEvent(Nip01Event event) {
    for (final tag in event.tags) {
      if (tag.length >= 3 && tag[0] == 'nonce') {
        return int.tryParse(tag[2]);
      }
    }
    return null;
  }

  static bool validateEvent(Nip01Event event) {
    final targetDifficulty = getTargetDifficultyFromEvent(event);
    if (targetDifficulty == null) {
      return true;
    }

    return checkDifficulty(event.id, targetDifficulty);
  }

  static int calculateCommitment(String eventId) {
    final difficulty = getDifficulty(eventId);
    return difficulty > 0 ? (1 << difficulty) : 0;
  }
}
