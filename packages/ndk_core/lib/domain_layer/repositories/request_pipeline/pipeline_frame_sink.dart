import '../../entities/relay_connection_key.dart';

/// Inbound frames the standalone auth component handles before request routing.
abstract interface class PipelineFrameSink {
  /// Returns true when the frame belonged to auth and must not be routed as a
  /// request frame.
  bool handleFrame(RelayConnectionKey key, String raw);

  /// Invalidates auth state tied to the previous transport generation.
  void onTransportChanged(RelayConnectionKey key);
}
