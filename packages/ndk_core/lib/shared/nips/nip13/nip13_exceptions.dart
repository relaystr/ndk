/// Thrown when mining used up the `maxIterations` the caller allowed without
/// reaching the target difficulty.
class Nip13MaxIterationsException implements Exception {
  /// difficulty the caller asked for, in leading zero bits
  final int targetDifficulty;

  /// number of nonces tried
  final int maxIterations;

  /// no nonce tried reached [targetDifficulty]
  Nip13MaxIterationsException({
    required this.targetDifficulty,
    required this.maxIterations,
  });

  @override
  String toString() =>
      'Nip13MaxIterationsException: difficulty $targetDifficulty not reached '
      'after $maxIterations iterations';
}

/// Thrown when the caller's `cancelSignal` completed before mining reached the
/// target difficulty.
class Nip13CancelledException implements Exception {
  /// difficulty the caller asked for, in leading zero bits
  final int targetDifficulty;

  /// mining was cancelled before reaching [targetDifficulty]
  Nip13CancelledException(this.targetDifficulty);

  @override
  String toString() =>
      'Nip13CancelledException: mining at difficulty $targetDifficulty was '
      'cancelled';
}
