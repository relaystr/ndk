import '../relay_connection_key.dart';

/// Observable auth transitions. The request coordinator consumes these to keep
/// REQ retries aligned with the NIP-42 handshake.
sealed class PipelineAuthEvent {
  final RelayConnectionKey key;

  const PipelineAuthEvent(this.key);
}

class PipelineAuthAccepted extends PipelineAuthEvent {
  final String eventId;

  const PipelineAuthAccepted(super.key, this.eventId);
}

class PipelineAuthFailed extends PipelineAuthEvent {
  final String reason;

  const PipelineAuthFailed(super.key, this.reason);
}

class PipelineAuthTransportChanged extends PipelineAuthEvent {
  const PipelineAuthTransportChanged(super.key);
}
