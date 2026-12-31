import 'dart:async';
import 'dart:convert';

import '../../../config/request_defaults.dart';
import '../../../data_layer/models/request_pipeline/request_pipeline_models.dart';
import '../../../shared/decode_nostr_msg/decode_nostr_msg.dart';
import '../../../shared/logger/logger.dart';
import '../../../shared/nips/nip01/client_msg.dart';
import '../../entities/connection_source.dart';
import '../../entities/nip_01_event.dart';
import '../../entities/nostr_message_raw.dart';
import '../../entities/relay_connection_key.dart';
import '../../entities/relay_connectivity.dart';
import '../../entities/relay_health.dart';
import '../../entities/relay_publish_outcome.dart';
import '../../repositories/nostr_transport.dart';
import '../../repositories/request_pipeline/pipeline_frame_sink.dart';

typedef _PublishKey = ({
  RelayConnectionKey key,
  int generation,
  String eventId,
});

/// Standalone relay pool for the request and broadcast pipelines.
///
/// It owns transports, NIP-01 REQ/CLOSE/EVENT frames, inbound frame routing,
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
  final Map<RelayConnectionKey, Future<String?>> _connecting = {};
  final Map<RelayConnectionKey, int> _generations = {};
  final Map<RelayConnectionKey, Timer> _reconnectTimers = {};

  final Map<String, PipelineRelayRequest> _requests = {};
  final Map<String, Set<Completer<void>>> _requestSentWaiters = {};

  /// Wire ids whose REQ went out, kept until the request is unregistered.
  /// Unlike `openRequestIds`, they outlive a connection that drops.
  final Set<String> _sentWireIds = {};
  final Map<String, bool> _retiredWireIds = {};
  static const int _maxRetiredWireIds = 1024;

  final Map<_PublishKey, Set<Completer<RelayPublishOutcome>>> _publishes = {};
  static const int _maxOkMessageLength = 1024;

  final Set<void Function(String relayUrl, String message)> _noticeListeners =
      {};

  final StreamController<Set<String>> _connectedRelays =
      StreamController<Set<String>>.broadcast();

  /// Relays with at least one open connection.
  Set<String> get connectedRelayUrls => {
    for (final connection in _connections.values)
      if (connection.isConnected) connection.key.url,
  };

  /// Every connection of this pool, open or not. A relay can hold several, one
  /// per identity.
  List<RelayConnectivity> get connections => [
    for (final connection in _connections.values)
      RelayConnectivity(
        key: connection.key,
        relay: connection.relay,
        relayTransport: connection.transport,
      )..stats = connection.stats,
  ];

  /// Emits [connectedRelayUrls] whenever a connection opens or goes away.
  Stream<Set<String>> get connectedRelayUrlChanges => _connectedRelays.stream;

  final Map<String, RelayHealth> _health = {};
  static const int _maxHealthEntries = 1000;
  static const int _maxHealthAttempts = 16;

  /// What the last connection attempts to each relay came to, by relay url.
  /// Relays not tried for the longest are forgotten first.
  Map<String, RelayHealth> get relayHealth {
    final connected = connectedRelayUrls;
    return {
      for (final MapEntry(key: url, value: health) in _health.entries)
        url: RelayHealth(
          isConnected: connected.contains(url),
          successes: health.successes,
          failures: health.failures,
        ),
    };
  }

  void _recordAttempt(PipelineRelayConnection connection, {required bool ok}) {
    if (ok) {
      connection.relay.succeededToConnect();
      connection.stats.connections++;
    } else {
      connection.relay.failedToConnect();
      connection.stats.connectionErrors++;
    }

    final url = connection.key.url;
    final known = _health.remove(url) ?? const RelayHealth();
    final attempts = known.successes + known.failures;
    final divisor = attempts < _maxHealthAttempts ? 1 : 2;
    _health[url] = RelayHealth(
      successes: known.successes ~/ divisor + (ok ? 1 : 0),
      failures: known.failures ~/ divisor + (ok ? 0 : 1),
    );
    if (_health.length > _maxHealthEntries) _health.remove(_health.keys.first);
  }

  void _reportConnectivity() => _connectedRelays.add(connectedRelayUrls);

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
    _sentWireIds.remove(wireId);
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

  /// Waits until a REQ of request [requestId] is sent on a connected relay
  /// (the pipeline's counterpart of `RelayManager.waitForRequestSent`, which
  /// NWC uses before publishing a request whose response it must not miss).
  Future<void> waitForRequestSent(String requestId, Duration timeout) async {
    if (_isSent(requestId)) return;
    final waiter = Completer<void>();
    _requestSentWaiters.putIfAbsent(requestId, () => {}).add(waiter);
    try {
      await waiter.future.timeout(
        timeout,
        onTimeout: () => throw TimeoutException(
          'NWC response subscription was not sent',
          timeout,
        ),
      );
    } finally {
      final waiters = _requestSentWaiters[requestId];
      waiters?.remove(waiter);
      if (waiters != null && waiters.isEmpty) {
        _requestSentWaiters.remove(requestId);
      }
    }
  }

  bool _isSent(String requestId) => _requests.values.any((request) {
    if (request.requestId != requestId || request.endedByRelay) return false;
    final connection = _connections[request.key];
    return connection != null &&
        connection.isConnected &&
        _sentWireIds.contains(request.wireId);
  });

  void _markSent(PipelineRelayRequest request) {
    _sentWireIds.add(request.wireId);
    for (final waiter
        in _requestSentWaiters.remove(request.requestId) ??
            <Completer<void>>{}) {
      if (!waiter.isCompleted) waiter.complete();
    }
  }

  /// Opens or reuses a connection for [key]. An authenticated key stays
  /// authenticated across reconnect; this pool never silently downgrades it.
  ///
  /// [connectTimeout] overrides the one of this pool. [failFast] gives up at the
  /// first error the transport reports, instead of letting it retry until the
  /// timeout. A call that joins a connection attempt shares its result.
  Future<bool> connect(
    RelayConnectionKey key, {
    ConnectionSource connectionSource = ConnectionSource.explicit,
    bool force = false,
    Duration? connectTimeout,
    bool failFast = false,
  }) async =>
      await tryConnect(
        key,
        connectionSource: connectionSource,
        force: force,
        connectTimeout: connectTimeout,
        failFast: failFast,
      ) ==
      null;

  /// Like [connect], but completes with why the connection did not open, or null
  /// once it is open.
  Future<String?> tryConnect(
    RelayConnectionKey key, {
    ConnectionSource connectionSource = ConnectionSource.explicit,
    bool force = false,
    Duration? connectTimeout,
    bool failFast = false,
  }) async {
    if (blockedRelays.contains(key.url)) return 'relay is blocked';

    final timeout = connectTimeout ?? this.connectTimeout;
    final inFlight = _connecting[key];
    if (!force && inFlight != null) return await inFlight;

    final existing = _connections[key];
    if (!force && existing != null) {
      if (existing.isConnected) return null;
      if (await _waitForOpen(existing, timeout, failFast: failFast)) {
        return null;
      }
      final replacement = _connecting[key];
      if (replacement != null) return await replacement;
      final current = _connections[key];
      if (current == null) return _connectionClosed;
      if (current.isConnected) return null;
    }

    final connectionFuture = _openConnection(
      key,
      connectionSource: connectionSource,
      previous: _connections[key],
      timeout: timeout,
      failFast: failFast,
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

  static const _connectionClosed = 'connection closed before it opened';

  Future<String?> _openConnection(
    RelayConnectionKey key, {
    required ConnectionSource connectionSource,
    required PipelineRelayConnection? previous,
    required Duration timeout,
    required bool failFast,
  }) async {
    _bumpGeneration(key);
    _auth?.onTransportChanged(key);

    if (previous != null) {
      await previous.close();
      if (!identical(_connections[key], previous)) return _connectionClosed;
    }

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

    final opened = await _waitForOpen(connection, timeout, failFast: failFast);
    if (!identical(_connections[key], connection)) return _connectionClosed;

    if (opened) {
      _recordAttempt(connection, ok: true);
      _reportConnectivity();
      if (previous != null) _replay(key, unsentToo: false);
      return null;
    }

    if (connection.stats.connectionErrors == 0) {
      _recordAttempt(connection, ok: false);
    }
    final reason =
        connection.lastTransportError?.toString() ??
        'no connection within ${timeout.inMilliseconds} ms';
    if (_carriesRequests(key)) {
      unawaited(_resumeRequestsOnceOpen(connection));
      return reason;
    }
    await connection.close();
    if (identical(_connections[key], connection)) {
      _connections.remove(key);
    }
    return reason;
  }

  bool _carriesRequests(RelayConnectionKey key) => _requests.values.any(
    (request) =>
        request.key == key &&
        !request.endedByRelay &&
        _sentWireIds.contains(request.wireId),
  );

  Future<void> _resumeRequestsOnceOpen(
    PipelineRelayConnection connection,
  ) async {
    final key = connection.key;
    final generation = generationOf(key);
    final opened = await _waitForOpen(
      connection,
      reconnectGiveUpTimeout,
      failFast: true,
    );
    if (!identical(_connections[key], connection) ||
        generationOf(key) != generation) {
      return;
    }
    if (!opened) {
      failRequestsLeftBehind(key);
      return;
    }
    _recordAttempt(connection, ok: true);
    _reportConnectivity();
    _replay(key, unsentToo: false);
  }

  /// Replaces every connection that is down right away, instead of waiting for
  /// its next reconnect attempt. Requests open on it are replayed.
  Future<void> reconnectDropped() => Future.wait([
    for (final MapEntry(:key, value: connection)
        in _connections.entries.toList())
      if (!connection.isConnected && !_connecting.containsKey(key))
        connect(
          key,
          connectionSource: connection.relay.connectionSource,
          force: true,
          failFast: true,
        ),
  ]);

  Future<bool> _waitForOpen(
    PipelineRelayConnection connection,
    Duration timeout, {
    required bool failFast,
  }) async {
    final deadline = DateTime.now().add(timeout);
    final knownErrors = connection.transportErrors;
    final key = connection.key;
    while (!DateTime.now().isAfter(deadline)) {
      final transport = connection.transport;
      if (transport == null || !identical(_connections[key], connection)) {
        return false;
      }
      if (transport.isOpen()) return true;
      if (failFast && connection.transportErrors > knownErrors) return false;
      try {
        await transport.ready.timeout(const Duration(milliseconds: 250));
        if (transport.isOpen()) continue;
      } catch (_) {
        // ready is recreated on reconnect; the loop re-reads it each time.
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    return connection.transport?.isOpen() ?? false;
  }

  /// Sends the REQ of a request passed to [register]. Returns a failure reason,
  /// or null on success. It is not sent once the request is unregistered.
  Future<String?> sendReq(PipelineRelayRequest request) async {
    if (blockedRelays.contains(request.relayUrl)) return 'relay is blocked';

    final connected = await connect(request.key);
    if (!connected) return 'could not connect';

    final connection = _connections[request.key];
    if (connection == null) return 'connection closed before sending';

    try {
      final sent = await _sendRegistered(connection, request);
      return sent ? null : 'request ended before it was sent';
    } catch (e) {
      return '$e';
    }
  }

  Future<bool> _sendRegistered(
    PipelineRelayConnection connection,
    PipelineRelayRequest request,
  ) async {
    final transport = await _readyTransport(connection);
    if (!identical(_requests[request.wireId], request)) return false;
    _checkOpen(connection, transport);
    transport.send(
      jsonEncode(
        ClientMsg(
          ClientMsgType.kReq,
          id: request.wireId,
          filters: request.filters,
        ).toJson(),
      ),
    );
    connection.stats.openRequestIds.add(request.wireId);
    request.sent = true;
    request.sentAuthenticated = _auth?.isAuthenticated(request.key) ?? false;
    _markSent(request);
    return true;
  }

  /// Sends CLOSE unless the REQ never went out or the relay already ended it.
  void sendClose(PipelineRelayRequest request) {
    if (request.endedByRelay || !_sentWireIds.contains(request.wireId)) return;
    final connection = _connections[request.key];
    if (connection == null) return;

    connection.stats.openRequestIds.remove(request.wireId);
    unawaited(
      _send(
        connection,
        ClientMsg(ClientMsgType.kClose, id: request.wireId),
      ).catchError((Object _) {}),
    );
  }

  /// Sends a signed [event] on the connection for [key] and completes with what
  /// the relay did with it. It never throws.
  ///
  /// An `OK` only answers events sent on the same connection since it last
  /// opened. Concurrent calls for the same event and [key] share one `EVENT`
  /// frame and its outcome, each with its own [timeout], which starts once the
  /// frame is sent. A call made after the relay answered sends the event again.
  ///
  /// An event left unanswered when the connection drops is reported as
  /// [RelayPublishStatus.disconnected] and is not sent again on reconnect. A
  /// refusal with `auth-required` is reported as [RelayPublishStatus.rejected]:
  /// authenticating and sending again is up to the caller.
  Future<RelayPublishOutcome> publish(
    RelayConnectionKey key,
    Nip01Event event, {
    required Duration timeout,
    ConnectionSource connectionSource = ConnectionSource.explicit,
  }) async {
    if (event.sig == null) return _notSent('event is not signed');
    if (blockedRelays.contains(key.url)) return _notSent('relay is blocked');

    try {
      if (!await connect(key, connectionSource: connectionSource)) {
        return _notSent('could not connect');
      }
      final connection = _connections[key];
      if (connection == null) {
        return _notSent('connection closed before sending');
      }
      final transport = await _readyTransport(connection);
      _checkOpen(connection, transport);
      return await _publishOn(transport, key, event, timeout);
    } catch (e) {
      return _notSent('$e');
    }
  }

  static RelayPublishOutcome _notSent(String message) =>
      RelayPublishOutcome(RelayPublishStatus.notSent, message: message);

  Future<RelayPublishOutcome> _publishOn(
    NostrTransport transport,
    RelayConnectionKey key,
    Nip01Event event,
    Duration timeout,
  ) async {
    final publishKey = (
      key: key,
      generation: generationOf(key),
      eventId: event.id,
    );
    final waiter = Completer<RelayPublishOutcome>();
    final waiters = _publishes.putIfAbsent(publishKey, () => {});
    final alreadySent = waiters.isNotEmpty;
    waiters.add(waiter);
    try {
      if (!alreadySent) {
        transport.send(
          jsonEncode(ClientMsg(ClientMsgType.kEvent, event: event).toJson()),
        );
      }
      return await waiter.future.timeout(
        timeout,
        onTimeout: () => const RelayPublishOutcome(RelayPublishStatus.timedOut),
      );
    } finally {
      waiters.remove(waiter);
      if (waiters.isEmpty && identical(_publishes[publishKey], waiters)) {
        _publishes.remove(publishKey);
      }
    }
  }

  void _handleOk(
    RelayConnectionKey key,
    PipelineRelayConnection connection,
    dynamic data,
  ) {
    if (!identical(_connections[key], connection)) return;
    if (data is! List || data.length < 3) return;
    final eventId = data[1];
    final accepted = data[2];
    if (eventId is! String || accepted is! bool) return;

    final message = data.length > 3 ? data[3] : null;
    _resolvePublish(
      (key: key, generation: generationOf(key), eventId: eventId),
      RelayPublishOutcome(
        accepted ? RelayPublishStatus.accepted : RelayPublishStatus.rejected,
        message: message is String ? _capOkMessage(message) : null,
      ),
    );
  }

  static String _capOkMessage(String message) =>
      message.length > _maxOkMessageLength
      ? message.substring(0, _maxOkMessageLength)
      : message;

  void _resolvePublish(_PublishKey publishKey, RelayPublishOutcome outcome) {
    for (final waiter
        in _publishes.remove(publishKey) ??
            const <Completer<RelayPublishOutcome>>{}) {
      waiter.complete(outcome);
    }
  }

  void _failPublishesLeftBehind(RelayConnectionKey key) {
    for (final publishKey in _publishes.keys.toList()) {
      if (publishKey.key != key) continue;
      _resolvePublish(
        publishKey,
        const RelayPublishOutcome(
          RelayPublishStatus.disconnected,
          message: 'connection gone before the relay answered',
        ),
      );
    }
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
    final transport = await _readyTransport(connection);
    _checkOpen(connection, transport);
    transport.send(jsonEncode(message.toJson()));
  }

  Future<NostrTransport> _readyTransport(
    PipelineRelayConnection connection,
  ) async {
    final transport = connection.transport;
    if (transport == null) {
      throw StateError('no transport for ${connection.key.canonical}');
    }

    try {
      await transport.ready.timeout(const Duration(milliseconds: 500));
    } catch (_) {
      // _checkOpen is the authoritative check.
    }
    return transport;
  }

  void _checkOpen(
    PipelineRelayConnection connection,
    NostrTransport transport,
  ) {
    if (!identical(_connections[connection.key], connection) ||
        !identical(connection.transport, transport) ||
        !transport.isOpen()) {
      throw StateError('connection is not open');
    }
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
    if (msg.type == NostrMessageRawType.ok) {
      _handleOk(key, connection, msg.otherData);
      return;
    }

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
      final request = _requestOn(key, wireId);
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
      final request = _requestOn(key, wireId);
      if (request == null || !request.sent) return;

      if (msg.type == NostrMessageRawType.eose) {
        if (request.closeOnEose) {
          sendClose(request);
          request.endedByRelay = true;
        }
        request.onEose(key.url);
      } else {
        connection.stats.openRequestIds.remove(wireId);
        request.endedByRelay = true;
        final message = data.length > 2 ? data[2] : null;
        request.onClosed(message is String ? message : null, key.url);
      }
    }
  }

  /// The request [wireId] if it belongs to the connection for [key]. Wire ids
  /// are guessable by other relays, which must not answer in its place.
  PipelineRelayRequest? _requestOn(RelayConnectionKey key, String wireId) {
    final request = _requests[wireId];
    return request?.key == key ? request : null;
  }

  int _bumpGeneration(RelayConnectionKey key) {
    final next = generationOf(key) + 1;
    _generations[key] = next;
    _failPublishesLeftBehind(key);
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
    _recordAttempt(connection, ok: true);
    _reportConnectivity();
    replayOpenRequests(key);
    Logger.log.d(
      () =>
          'pipeline connection reconnected as ${key.canonical} '
          '(generation $generation)',
    );
  }

  void _handleDisconnect(
    RelayConnectionKey key,
    PipelineRelayConnection connection,
    Object? error,
  ) {
    if (!identical(_connections[key], connection)) return;
    _recordAttempt(connection, ok: false);
    if (error != null) {
      connection.transportErrors++;
      connection.lastTransportError = error;
    }
    connection.stats.openRequestIds.clear();
    _bumpGeneration(key);
    _auth?.onTransportChanged(key);
    _reportConnectivity();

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

  /// Whether the connection for [key] is down and may still come back. Its
  /// requests are then replayed, or fail once it is given up on.
  bool isReconnecting(RelayConnectionKey key) {
    final connection = _connections[key];
    return connection != null && !connection.isConnected;
  }

  /// Replays subscriptions that survived a transport replacement.
  void replayOpenRequests(RelayConnectionKey key) =>
      _replay(key, unsentToo: true);

  void _replay(RelayConnectionKey key, {required bool unsentToo}) {
    final connection = _connections[key];
    if (connection == null || !connection.isConnected) return;

    for (final request in _requests.values.toList()) {
      if (request.key != key || request.endedByRelay) continue;
      if (!unsentToo && !_sentWireIds.contains(request.wireId)) continue;
      unawaited(
        _sendRegistered(connection, request).catchError((Object _) => false),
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
    _reportConnectivity();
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
