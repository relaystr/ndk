import 'dart:async';

import '../../../domain_layer/entities/connection_source.dart';
import '../../../domain_layer/entities/relay.dart';
import '../../../domain_layer/entities/relay_connection_key.dart';
import '../../../domain_layer/entities/relay_stats.dart';
import '../../../domain_layer/repositories/nostr_transport.dart';
import '../../../shared/logger/logger.dart';

/// Pipeline-owned connection. It intentionally shares no state with the legacy
/// relay manager: the request pipeline creates and owns its own transports.
class PipelineRelayConnection {
  final RelayConnectionKey key;
  final Relay relay;
  final RelayStats stats = RelayStats();

  NostrTransport? transport;
  StreamSubscription? subscription;

  /// Errors the transport reported, failed connection attempts included.
  int transportErrors = 0;

  /// The latest of them, null if there was none.
  Object? lastTransportError;

  PipelineRelayConnection({
    required this.key,
    required ConnectionSource connectionSource,
  }) : relay = Relay(url: key.url, connectionSource: connectionSource);

  bool get isConnected => transport != null && transport!.isOpen();
  bool get isConnecting => transport != null && transport!.isConnecting();

  Future<void> close() async {
    final subscription = this.subscription;
    final transport = this.transport;
    this.subscription = null;
    this.transport = null;
    stats.openRequestIds.clear();

    if (subscription != null) {
      await subscription.cancel();
    }
    if (transport != null) {
      await transport.close().timeout(
        const Duration(seconds: 3),
        onTimeout: () {
          Logger.log.w(
            () => 'timeout while closing pipeline socket ${key.url}',
          );
        },
      );
    }
  }
}
