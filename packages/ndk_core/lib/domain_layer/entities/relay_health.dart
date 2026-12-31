/// What was recently observed about a relay.
class RelayHealth {
  /// whether a connection to it is open
  final bool isConnected;

  /// how many connection attempts succeeded
  final int successes;

  /// how many connections failed to open or went away
  final int failures;

  /// Creates an observation.
  const RelayHealth({
    this.isConnected = false,
    this.successes = 0,
    this.failures = 0,
  });

  /// Share of failed attempts, 0 while connected or never tried.
  double get failureRate {
    final attempts = successes + failures;
    return isConnected || attempts <= 0 ? 0 : failures / attempts;
  }
}
