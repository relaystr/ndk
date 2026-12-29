/// Thrown when a broadcast requires an identity that cannot sign, so no
/// connection can carry it. Nothing is sent: falling back to the anonymous
/// connection is exactly what [AuthPolicyRequire] rules out.
class BroadcastAuthUnavailableException implements Exception {
  /// identity the broadcast required
  final String pubkey;

  /// the required identity cannot sign, so nothing was sent
  BroadcastAuthUnavailableException(this.pubkey);

  @override
  String toString() =>
      'BroadcastAuthUnavailableException: $pubkey cannot sign, so no '
      'connection can carry this broadcast';
}

/// Thrown when a new event cannot refer to another one the way its NIP
/// requires, because of what that other event contains. Nothing is sent.
class UnreferenceableEventException implements Exception {
  /// id of the event that cannot be referred to
  final String eventId;

  /// what makes the event unusable
  final String reason;

  /// [eventId] cannot be referred to because of [reason]
  UnreferenceableEventException(this.eventId, this.reason);

  @override
  String toString() =>
      'UnreferenceableEventException: cannot refer to $eventId, $reason';
}
