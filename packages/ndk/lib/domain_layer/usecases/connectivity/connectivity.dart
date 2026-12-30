import 'package:ndk_core/domain_layer/entities/relay_connectivity.dart';
import 'package:ndk_core/domain_layer/entities/relay_info.dart';
import 'package:ndk_core/domain_layer/usecases/relay_manager.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/pipeline_connection_pool.dart';

/// get connectivity status \
/// & update ndk about your application connectivity for faster reconnects
class Connectivy {
  final RelayManager _relayManager;
  final PipelineRelayPool? _pipelineRelayPool;

  Connectivy(this._relayManager, {this._pipelineRelayPool});

  /// every connection as it is right now, open or not \
  /// a relay can hold several, so group by [RelayConnectivity.url] if needed \
  /// the connections of the request and broadcast pipelines are included
  List<RelayConnectivity> get connections => [
    ..._relayManager.globalState.relays.values,
    ...?_pipelineRelayPool?.connections,
  ];

  /// streams [connections] whenever one of them changes
  Stream<List<RelayConnectivity>> get relayConnectivityChanges {
    final pool = _pipelineRelayPool;
    if (pool == null) return _relayManager.relayConnectivityChanges;

    return Stream.multi((listener) {
      void report(Object _) => listener.add(connections);
      final subscriptions = [
        _relayManager.relayConnectivityChanges.listen(report),
        pool.connectedRelayUrlChanges.listen(report),
      ];
      listener.onCancel = () => Future.wait([
        for (final subscription in subscriptions) subscription.cancel(),
      ]);
    }, isBroadcast: true);
  }

  /// NIP-11 info of the relay at [url], fetched once and then cached \
  /// returns null when the relay does not provide it
  Future<RelayInfo?> getRelayInfo(String url) =>
      _relayManager.getRelayInfo(url);

  /// forces all relays to reconnect \
  /// use this for faster reconnects based on your application/os connectivity \
  Future<void> tryReconnect() async {
    await Future.wait([
      _reconnectRelayManager(),
      ?_pipelineRelayPool?.reconnectDropped(),
    ]);
  }

  Future<void> _reconnectRelayManager() async {
    final relayConnectivities = _relayManager.globalState.relays.values
        .toList();

    for (final rConnectivity in relayConnectivities) {
      if (!rConnectivity.isConnected) {
        await _relayManager
            .reconnectConnection(
              rConnectivity.key,
              connectionSource: rConnectivity.relay.connectionSource,
              force: true,
            )
            .then((connected) {
              _relayManager.updateRelayConnectivity();
              if (connected) {
                _relayManager.reSubscribeInFlightSubscriptions(rConnectivity);
              }
            });
      }
    }
  }
}
