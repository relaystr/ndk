import 'package:ndk_core/shared/nips/nip13/nip13.dart';
import 'package:ndk_core/shared/nips/nip13/nip13_exceptions.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';

class ProofOfWork {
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
  Future<Nip01Event> minePoW({
    required Nip01Event event,
    required int targetDifficulty,
    int? maxIterations,
    Future<void>? cancelSignal,
  }) {
    return Nip13.mineEvent(
      event,
      targetDifficulty,
      maxIterations: maxIterations,
      cancelSignal: cancelSignal,
    );
  }

  /// Get the proof of work difficulty of this event

  int getPoWDifficulty(Nip01Event event) {
    return Nip13.getDifficulty(event.id);
  }

  /// Check if this event meets a specific difficulty target
  bool checkPoWDifficulty({
    required Nip01Event event,
    required int targetDifficulty,
  }) {
    return Nip13.checkDifficulty(event.id, targetDifficulty);
  }

  /// Get the target difficulty from nonce tag if present

  int? getTargetDifficultyFromEvent(Nip01Event event) {
    return Nip13.getTargetDifficultyFromEvent(event);
  }

  /// Calculate the commitment (work done) for this event
  int powCommitment(Nip01Event event) {
    return Nip13.calculateCommitment(event.id);
  }
}
