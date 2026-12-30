import 'dart:async';

import 'package:ndk/entities.dart';
import 'package:ndk/domain_layer/usecases/connectivity/connectivity.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/ndk_core.dart'
    show NostrTransport, NostrTransportFactory, PipelineRelayPool;
import 'package:test/test.dart';

import '../../helpers/test_ndk.dart';
import '../../mocks/mock_event_verifier.dart';
import '../../mocks/mock_relay.dart';

class _CountingPool extends PipelineRelayPool {
  int reconnects = 0;

  _CountingPool() : super(transportFactory: _NoTransports());

  @override
  Future<void> reconnectDropped() async => reconnects++;
}

class _NoTransports implements NostrTransportFactory {
  @override
  NostrTransport call(
    String url, {
    Function? onReconnect,
    Function(int?, Object?, String?)? onDisconnect,
  }) => throw UnimplementedError();
}

void main() async {
  group('connectivity test', () {
    late MockRelay relay0;
    late MockRelay relay1;
    late Ndk ndk;

    setUp(() async {
      relay0 = MockRelay(name: "relay 0", explicitPort: 5197);
      relay1 = MockRelay(name: "relay 1", explicitPort: 5198);

      await relay0.startServer();
      await relay1.startServer();

      final cache = MemCacheManager();
      final NdkConfig config = NdkConfig(
        eventVerifier: MockEventVerifier(),
        cache: cache,
        bootstrapRelays: [relay0.url],
        // logLevel: Logger.logLevels.trace,
        ignoreRelays: [],
      );

      ndk = createTestNdk(config);

      await ndk.relays.seedRelaysConnected;
    });

    tearDown(() async {
      await ndk.destroy();
      await relay0.stopServer();
      await relay1.stopServer();
    });

    test('tryReconnect also reaches the pipeline connections', () async {
      final pool = _CountingPool();
      await Connectivy(ndk.relays, pipelineRelayPool: pool).tryReconnect();
      expect(pool.reconnects, 1);
    });

    test('state updates include the pipeline connections', () async {
      final pipelineNdk = Ndk(
        NdkConfig(
          eventVerifier: MockEventVerifier(),
          cache: MemCacheManager(),
          bootstrapRelays: [relay0.url],
          useRequestPipeline: true,
        ),
      );
      addTearDown(pipelineNdk.destroy);
      final changes = pipelineNdk.connectivity.relayConnectivityChanges;

      Future<void> reported({required bool connected}) => changes
          .firstWhere(
            (connections) => connections.any(
              (connection) =>
                  connection.url == relay1.url &&
                  connection.isConnected == connected,
            ),
          )
          .timeout(const Duration(seconds: 10));

      final opened = reported(connected: true);
      pipelineNdk.requests.subscription(
        filter: Filter(kinds: [1]),
        explicitRelays: [relay1.url],
      );
      await opened;

      final dropped = reported(connected: false);
      await relay1.stopServer();
      await dropped;
    });

    test('state updates are received', () async {
      final completer = Completer<List<RelayConnectivity>>();

      bool isConnected(List<RelayConnectivity> connections, String url) =>
          connections.any(
            (connection) => connection.url == url && connection.isConnected,
          );

      final subscription = ndk.connectivity.relayConnectivityChanges.listen((
        event,
      ) {
        // When we detect a change where one relay is disconnected, complete the completer
        if (isConnected(event, relay0.url) && isConnected(event, relay1.url)) {
          completer.complete(event);
        }
      });

      ndk.requests.query(
        filters: [
          Filter(kinds: [1]),
        ],
        explicitRelays: [relay1.url],
      );

      // Wait for the disconnection event with a timeout
      final result = await completer.future.timeout(
        Duration(seconds: 10),
        onTimeout: () =>
            throw TimeoutException('Relay connection event not received'),
      );

      expect(isConnected(result, relay0.url), true);
      expect(isConnected(result, relay1.url), true);

      subscription.cancel();
    });

    test('try reconnect', () async {
      ndk.requests.query(
        filters: [
          Filter(kinds: [1]),
        ],
        explicitRelays: [relay1.url],
      );

      await _waitForRelayConnectionState(ndk, relay1.url, true);
      expect(
        ndk
            .relays
            .globalState
            .relays[RelayConnectionKey.anonymous(relay0.url)]
            ?.isConnected,
        true,
      );
      expect(
        ndk
            .relays
            .globalState
            .relays[RelayConnectionKey.anonymous(relay1.url)]
            ?.isConnected,
        true,
      );

      await ndk.relays.resetTransport(relay1.url);

      await _waitForRelayConnectionState(ndk, relay1.url, false);
      expect(
        ndk
            .relays
            .globalState
            .relays[RelayConnectionKey.anonymous(relay0.url)]
            ?.isConnected,
        true,
      );
      expect(
        ndk
            .relays
            .globalState
            .relays[RelayConnectionKey.anonymous(relay1.url)]
            ?.isConnected,
        false,
      );

      await ndk.connectivity.tryReconnect();
      await _waitForRelayConnectionState(ndk, relay1.url, true);
      expect(
        ndk
            .relays
            .globalState
            .relays[RelayConnectionKey.anonymous(relay0.url)]
            ?.isConnected,
        true,
      );
      expect(
        ndk
            .relays
            .globalState
            .relays[RelayConnectionKey.anonymous(relay1.url)]
            ?.isConnected,
        true,
      );
    });
  });
}

Future<void> _waitForRelayConnectionState(
  Ndk ndk,
  String relayUrl,
  bool expectedState,
) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));

  while (DateTime.now().isBefore(deadline)) {
    if (ndk
            .relays
            .globalState
            .relays[RelayConnectionKey.anonymous(relayUrl)]
            ?.isConnected ==
        expectedState) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }

  throw TimeoutException(
    'Relay $relayUrl did not reach expected connection state $expectedState',
  );
}
