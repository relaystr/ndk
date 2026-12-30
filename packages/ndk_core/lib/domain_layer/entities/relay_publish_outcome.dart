/// What became of an event sent to a relay.
enum RelayPublishStatus {
  /// the relay answered `OK` with `true`, duplicates included
  accepted,

  /// the relay answered `OK` with `false`
  rejected,

  /// the relay asked for NIP-42 authentication and none could be given
  authRefused,

  /// the relay did not answer in time, it may still have stored the event
  timedOut,

  /// the connection went away before the relay answered, it may still have
  /// stored the event
  disconnected,

  /// the event never reached the relay
  notSent,
}

/// Where an event stands on a single relay, and why.
class RelayPublishOutcome {
  /// what became of the event
  final RelayPublishStatus status;

  /// why, when there is a reason to give: the message of an `OK`, or what kept
  /// the event from being sent
  final String? message;

  /// creates a new [RelayPublishOutcome]
  const RelayPublishOutcome(this.status, {this.message});

  /// whether the relay confirmed it has the event
  bool get isAccepted => status == RelayPublishStatus.accepted;

  @override
  String toString() =>
      message == null ? status.name : '${status.name}: $message';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RelayPublishOutcome &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          message == other.message;

  @override
  int get hashCode => Object.hash(status, message);
}
