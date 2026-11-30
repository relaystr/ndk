import 'dart:async';
import 'dart:convert';

import '../../../config/request_defaults.dart';
import '../../../shared/decode_nostr_msg/decode_nostr_msg.dart';
import '../../../shared/logger/logger.dart';
import '../../../shared/nips/nip01/client_msg.dart';
import '../../entities/auth_policy.dart';
import '../../entities/connection_source.dart';
import '../../entities/filter.dart';
import '../../entities/nip_01_event.dart';
import '../../entities/nostr_message_raw.dart';
import '../../entities/relay.dart';
import '../../entities/relay_connection_key.dart';
import '../../entities/relay_stats.dart';
import '../../repositories/nostr_transport.dart';

/// Inbound frames the standalone auth component handles before request routing.
abstract interface class PipelineFrameSink {
  /// Returns true when the frame belonged to auth and must not be routed as a
  /// request frame.
  bool handleFrame(RelayConnectionKey key, String raw);

  /// Invalidates auth state tied to the previous transport generation.
  void onTransportChanged(RelayConnectionKey key);
}

/// One REQ executed by the request pipeline.
class PipelineRelayRequest {
  final String requestId;
  final String planVersion;
  final int subrequestIndex;
  final int subrequestTotal;
  final String wireId;
  final RelayConnectionKey key;
  final List<Filter> filters;
  final AuthPolicy? auth;

  /// Queries are considered ended on EOSE; subscriptions are not.
  final bool closeOnEose;

  final void Function(Nip01Event event, String relayUrl) onEvent;
  final void Function(String relayUrl) onEose;
  final void Function(String? message, String relayUrl) onClosed;
  final void Function(Object? error, String relayUrl) onError;

  /// True once the relay ended this subscription, so local teardown must not
  /// send a redundant CLOSE.
  bool endedByRelay = false;

  /// Number of auth-required CLOSED retries already attempted.
  int authRetries;

  PipelineRelayRequest({
    required this.requestId,
    required this.planVersion,
    required this.subrequestIndex,
    required this.subrequestTotal,
    required this.wireId,
    required this.key,
    required this.filters,
    required this.auth,
    required this.closeOnEose,
    required this.onEvent,
    required this.onEose,
    required this.onClosed,
    required this.onError,
    this.authRetries = 0,
  });

  String get relayUrl => key.url;
}

/// Pipeline-owned connection. It intentionally shares no state with the legacy
/// relay manager: the request pipeline creates and owns its own transports.
class PipelineRelayConnection {
  final RelayConnectionKey key;
  final Relay relay;
  final RelayStats stats = RelayStats();

  NostrTransport? transport;
  StreamSubscription? subscription;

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

/// Standalone relay pool for the request pipeline.
///
/// It owns transports, NIP-01 REQ/CLOSE frames, inbound frame routing,
/// reconnect replay and request-sent bookkeeping. It never calls
/// `RelayManager`, and the auth component is a separate collaborator injected
/// through [attachAuth].
class PipelineRelayPool {
  final NostrTransportFactory transportFactory;
  final Set<String> blockedRelays;
  final Duration connectTimeout;
  final Duration reconnectGiveUpTimeout;

  PipelineRelayPool({
    required this.transportFactory,
    Set<String>? blockedRelays,
    this.connectTimeout = const Duration(
      seconds: RequestDefaults.DEFAULT_WEB_SOCKET_CONNECT_TIMEOUT,
    ),
    this.reconnectGiveUpTimeout = const Duration(seconds: 10),
  }) : blockedRelays = blockedRelays ?? const <String>{};

  PipelineFrameSink? _auth;

  /// Attaches the standalone auth component. Call once during initialization,
  /// before any pipeline request is executed.
  void attachAuth(PipelineFrameSink auth) => _auth = auth;

  final Map<RelayConnectionKey, PipelineRelayConnection> _connections = {};
  final Map<RelayConnectionKey, Future<bool>> _connecting = {};
  final Map<RelayConnectionKey, int> _generations = {};
  final Map<RelayConnectionKey, Timer> _reconnectTimers = {};

  final Map<String, PipelineRelayRequest> _requests = {};
  final Map<String, bool> _retiredWireIds = {};
  static const int _maxRetiredWireIds = 1024;

  final Set<void Function(String relayUrl, String message)> _noticeListeners =
      {};

  int generationOf(RelayConnectionKey key) => _generations[key] ?? 0;

  void addNoticeListener(
    void Function(String relayUrl, String message) listener,
  ) => _noticeListeners.add(listener);

  void removeNoticeListener(
    void Function(String relayUrl, String message) listener,
  ) => _noticeListeners.remove(listener);

  /// Registers a REQ so inbound frames can be routed back to it. Re-registering
  /// a wire id replaces the binding, which is what an auth retry needs.
  void register(PipelineRelayRequest request) {
    _retiredWireIds.remove(request.wireId);
    _requests[request.wireId] = request;
  }

  void unregister(String wireId) {
    _requests.remove(wireId);
    _retiredWireIds.remove(wireId);
    _retiredWireIds[wireId] = true;
    while (_retiredWireIds.length > _maxRetiredWireIds) {
      _retiredWireIds.remove(_retiredWireIds.keys.first);
    }
  }

  PipelineRelayRequest? request(String wireId) => _requests[wireId];

  List<PipelineRelayRequest> forRequest(String requestId) => _requests.values
      .where((request) => request.requestId == requestId)
      .toList();

  /// Opens or reuses a connection for [key]. An authenticated key stays
  /// authenticated across reconnect; this pool never silently downgrades it.
  Future<bool> connect(
    RelayConnectionKey key, {
    ConnectionSource connectionSource = ConnectionSource.explicit,
    bool force = false,
  }) async {
    if (blockedRelays.contains(key.url)) return false;

    final inFlight = _connecting[key];
    if (!force && inFlight != null) return await inFlight;

    final existing = _connections[key];
    if (!force && existing != null) {
      if (existing.isConnected) return true;
      if (await _waitForOpen(existing)) return true;
    }

    final connectionFuture = _openConnection(
      key,
      connectionSource: connectionSource,
      previous: force ? existing : null,
    );
    _connecting[key] = connectionFuture;
    try {
      return await connectionFuture;
    } finally {
      if (identical(_connecting[key], connectionFuture)) {
        _connecting.remove(key);
      }
    }
  }

  Future<bool> _openConnection(
    RelayConnectionKey key, {
    required ConnectionSource connectionSource,
    PipelineRelayConnection? previous,
  }) async {
    _bumpGeneration(key);
    _auth?.onTransportChanged(key);

    if (previous != null) await previous.close();

    final connection = PipelineRelayConnection(
      key: key,
      connectionSource: connectionSource,
    );
    _connections[key] = connection;

    final transport = transportFactory(
      key.url,
      onReconnect: () => _handleReconnect(key, connection),
      onDisconnect: (code, error, reason) =>
          _handleDisconnect(key, connection, error),
    );
    connection.transport = transport;
    connection.subscription = transport.listen(
      (message) => _handleMessage(key, connection, message),
      onError: (Object error, StackTrace? stack) =>
          _handleDisconnect(key, connection, error),
      onDone: () => _handleDisconnect(key, connection, null),
    );

    final opened = await _waitForOpen(connection);
    if (!identical(_connections[key], connection)) return false;

    if (opened) {
      connection.relay.succeededToConnect();
      connection.stats.connections++;
      return true;
    }

    connection.relay.failedToConnect();
    connection.stats.connectionErrors++;
    await connection.close();
    if (identical(_connections[key], connection)) {
      _connections.remove(key);
    }
    return false;
  }

  Future<bool> _waitForOpen(PipelineRelayConnection connection) async {
    final deadline = DateTime.now().add(connectTimeout);
    final key = connection.key;
    while (!DateTime.now().isAfter(deadline)) {
      final transport = connection.transport;
      if (transport == null || !identical(_connections[key], connection)) {
        return false;
      }
      if (transport.isOpen()) return true;
      try {
        await transport.ready.timeout(const Duration(milliseconds: 250));
      } catch (_) {
        // ready is recreated on reconnect; the loop re-reads it each time.
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    return connection.transport?.isOpen() ?? false;
  }

  /// Sends a REQ. Returns a failure reason, or null on success.
  Future<String?> sendReq(PipelineRelayRequest request) async {
    if (blockedRelays.contains(request.relayUrl)) return 'relay is blocked';

    final connected = await connect(request.key);
    if (!connected) return 'could not connect';

    final connection = _connections[request.key];
    if (connection == null) return 'connection closed before sending';

    try {
      await _send(
        connection,
        ClientMsg(
          ClientMsgType.kReq,
          id: request.wireId,
          filters: request.filters,
        ),
      );
      connection.stats.openRequestIds.add(request.wireId);
      return null;
    } catch (e) {
      return '$e';
    }
  }

  /// Sends CLOSE unless the relay already ended the subscription.
  void sendClose(PipelineRelayRequest request) {
    if (request.endedByRelay) return;
    final connection = _connections[request.key];
    if (connection == null) return;

    _send(
      connection,
      ClientMsg(ClientMsgType.kClose, id: request.wireId),
    ).then((_) {
      connection.stats.openRequestIds.remove(request.wireId);
    }).catchError((Object _) {
      connection.stats.openRequestIds.remove(request.wireId);
    });
  }

  /// Sends a signed NIP-42 AUTH event. Called only by the auth component.
  Future<void> sendAuth(RelayConnectionKey key, Nip01Event event) async {
    final connection = _connections[key];
    if (connection == null) {
      throw StateError('no pipeline connection for ${key.canonical}');
    }
    await _send(connection, ClientMsg(ClientMsgType.kAuth, event: event));
  }

  Future<void> _send(
    PipelineRelayConnection connection,
    ClientMsg message,
  ) async {
    final transport = connection.transport;
    if (transport == null) {
      throw StateError('no transport for ${connection.key.canonical}');
    }

    try {
      await transport.ready.timeout(const Duration(milliseconds: 500));
    } catch (_) {
      // isOpen below is the authoritative check.
    }

    if (!identical(_connections[connection.key], connection) ||
        !identical(connection.transport, transport) ||
        !transport.isOpen()) {
      throw StateError('connection is not open');
    }

    transport.send(jsonEncode(message.toJson()));
  }

  void _handleMessage(
    RelayConnectionKey key,
    PipelineRelayConnection connection,
    dynamic raw,
  ) {
    if (raw is! String) return;

    // AUTH challenges and AUTH OKs belong to the separate auth component.
    if (_auth?.handleFrame(key, raw) ?? false) return;

    final msg = decodeNostrMsg(raw);
    if (msg.type == NostrMessageRawType.notice) {
      final data = msg.otherData;
      final text = data is List && data.length > 1 ? data[1] : null;
      if (text is String) {
        for (final listener in _noticeListeners.toList()) {
          listener(key.url, text);
        }
      }
      return;
    }

    if (msg.type == NostrMessageRawType.event) {
      final wireId = msg.requestId;
      if (wireId == null) return;
      final request = _requests[wireId];
      if (request == null) return;

      final event = msg.nip01Event;
      if (event == null) return;
      connection.stats.incStatsByNewEvent(event, raw.codeUnits.length);
      request.onEvent(
        event.copyWith(sources: [...event.sources, key.url]),
        key.url,
      );
      return;
    }

    if (msg.type == NostrMessageRawType.eose ||
        msg.type == NostrMessageRawType.closed) {
      final data = msg.otherData;
      if (data is! List || data.length < 2 || data[1] is! String) return;
      final wireId = data[1] as String;
      final request = _requests[wireId];
      if (request == null) return;

      connection.stats.openRequestIds.remove(wireId);
      if (msg.type == NostrMessageRawType.eose) {
        if (request.closeOnEose) request.endedByRelay = true;
        request.onEose(key.url);
      } else {
        request.endedByRelay = true;
        request.onClosed(
          data.length > 2 ? data[2] as String? : null,
          key.url,
        );
      }
    }
  }

  int _bumpGeneration(RelayConnectionKey key) {
    final next = generationOf(key) + 1;
    _generations[key] = next;
    return next;
  }

  void _handleReconnect(
    RelayConnectionKey key,
    PipelineRelayConnection connection,
  ) {
    if (!identical(_connections[key], connection)) return;
    _reconnectTimers.remove(key)?.cancel();
    final generation = _bumpGeneration(key);
    _auth?.onTransportChanged(key);
    connection.relay.succeededToConnect();
    connection.stats.connections++;
    replayOpenRequests(key);
    Logger.log.d(
      () => 'pipeline connection reconnected as ${key.canonical} '
      '(generation $generation)',
    );
  }

  void _handleDisconnect(
    RelayConnectionKey key,
    PipelineRelayConnection connection,
    Object? error,
  ) {
    if (!identical(_connections[key], connection)) return;
    connection.relay.failedToConnect();
    connection.stats.connectionErrors++;
    connection.stats.openRequestIds.clear();
    _bumpGeneration(key);
    _auth?.onTransportChanged(key);

    // The websocket client reconnects on its own. If it never succeeds, fail
    // REQs that are still waiting on this connection so the collector can
    // account for them without waiting for the request timeout.
    _reconnectTimers.remove(key)?.cancel();
    _reconnectTimers[key] = Timer(reconnectGiveUpTimeout, () {
      final current = _connections[key];
      if (identical(current, connection) && !connection.isConnected) {
        failRequestsLeftBehind(key);
      }
    });
  }

  /// Replays subscriptions that survived a transport replacement.
  void replayOpenRequests(RelayConnectionKey key) {
    final connection = _connections[key];
    if (connection == null || !connection.isConnected) return;

    for (final request in _requests.values.toList()) {
      if (request.key != key || request.endedByRelay) continue;
      unawaited(
        _send(
          connection,
          ClientMsg(
            ClientMsgType.kReq,
            id: request.wireId,
            filters: request.filters,
          ),
        ).then((_) {
          connection.stats.openRequestIds.add(request.wireId);
        }).catchError((Object _) {}),
      );
    }
  }

  /// Fails REQs that died with a connection before the relay answered them.
  void failRequestsLeftBehind(RelayConnectionKey key) {
    for (final request in _requests.values.toList()) {
      if (request.key != key || request.endedByRelay) continue;
      request.endedByRelay = true;
      request.onError(
        StateError('connection gone before the relay answered'),
        key.url,
      );
    }
  }

  Future<void> closeConnection(RelayConnectionKey key) async {
    _reconnectTimers.remove(key)?.cancel();
    final connection = _connections.remove(key);
    if (connection == null) return;
    _bumpGeneration(key);
    _auth?.onTransportChanged(key);
    await connection.close();
  }

  Future<void> closeAll() async {
    final keys = _connections.keys.toList();
    for (final key in keys) {
      await closeConnection(key);
    }
    for (final timer in _reconnectTimers.values) {
      timer.cancel();
    }
    _reconnectTimers.clear();
  }
}
