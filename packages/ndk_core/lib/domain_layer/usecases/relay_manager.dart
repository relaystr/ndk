import 'dart:async';
import 'dart:convert';

import 'package:rxdart/rxdart.dart';

import '../../config/bootstrap_relays.dart';
import '../../config/relay_defaults.dart';
import '../../config/request_defaults.dart';
import '../../shared/decode_nostr_msg/decode_nostr_msg.dart';
import '../../shared/helpers/relay_helper.dart';
import '../../shared/isolates/isolate_manager.dart';
import '../../shared/logger/logger.dart';
import '../../shared/nips/nip01/client_msg.dart';
import '../entities/account.dart';
import '../entities/auth_accounts.dart';
import '../entities/auth_handler.dart';
import '../entities/broadcast_state.dart';
import '../entities/connection_source.dart';
import '../entities/filter.dart';
import '../entities/global_state.dart';
import '../entities/nip_01_event.dart';
import '../entities/nostr_message_raw.dart';
import '../entities/relay.dart';
import '../entities/auth_policy.dart';
import '../entities/relay_connection_key.dart';
import '../entities/relay_connectivity.dart';
import '../entities/relay_info.dart';
import '../entities/request_state.dart';
import '../entities/tuple.dart';
import '../repositories/nostr_transport.dart';
import '../repositories/relay_info_repo.dart';
import 'engines/network_engine.dart';
import 'nip42/auth_event.dart';

///  relay manager, responsible for lifecycle of relays, sending messages, \
///  and help with tracking of requests
class RelayManager<T> {
  final Completer<void> _seedRelaysCompleter = Completer<void>();
  final Map<String, Set<Completer<void>>> _requestSentWaiters = {};

  static const String _connectionRemoved = "connection was removed";

  /// completes when all seed relays are connected
  Future<void> get seedRelaysConnected => _seedRelaysCompleter.future;

  /// global state obj
  GlobalState globalState;

  /// signer for nip-42 AUTH challenges from relays
  final AuthAccounts? _accounts;
  final RelayInfoRepo? _relayInfoRepo;
  final Map<String, Future<RelayInfo?>> _relayInfoCache = {};

  /// stores the last AUTH challenge per connection for late authentication;
  /// each socket gets its own challenge, so this cannot be keyed by relay
  final Map<RelayConnectionKey, String> _lastChallengePerConnection = {};

  /// AUTH events waiting for their OK, keyed by AUTH event id. The connection
  /// is part of the entry so a dying transport can fail its own.
  final Map<String, _PendingAuth> _pendingAuths = {};

  /// transport generation per connection, bumped whenever a socket dies or is
  /// replaced. Authentication carries the generation it started on, so nothing
  /// it produces can land on the socket that took its place.
  final Map<RelayConnectionKey, int> _transportGenerations = {};

  /// waiters for the AUTH challenge of a connection that is being authenticated
  final Map<RelayConnectionKey, Completer<String>> _challengeWaiters = {};

  /// in flight authentications, so concurrent callers share a single AUTH
  final Map<RelayConnectionKey, Future<bool>> _authenticating = {};

  /// connections whose AUTH event the relay accepted
  final Set<RelayConnectionKey> _authenticatedConnections = {};

  /// the account a connection was opened as, for identities the caller handed
  /// over instead of registering. A challenge can arrive long after whatever
  /// asked for that identity is gone, so the connection has to keep it
  final Map<RelayConnectionKey, Account> _boundAccounts = {};

  /// Tracks relay connect attempts that are still finishing setup so callers
  /// can wait for "socket open + listener attached", not just raw socket open.
  final Map<RelayConnectionKey, Completer<Tuple<bool, String>>>
  _connectReadyCompleters = {};

  /// timeout for AUTH callbacks (how long to wait for AUTH OK)
  final Duration authCallbackTimeout;

  /// how long to wait for a NIP-42 challenge once authentication was asked for
  final Duration authChallengeTimeout;

  /// asked before a connection bound to an identity is opened, see [AuthHandler]
  final AuthHandler? authHandler;

  /// in flight [authHandler] questions, so concurrent openings ask once
  final Map<RelayConnectionKey, Future<bool>> _consents = {};

  /// Handler for NIP-77 NEG-MSG messages
  void Function(String subscriptionId, RelayConnectionKey key, String payload)?
  onNegMsg;

  /// Handler for NIP-77 NEG-ERR messages
  void Function(String subscriptionId, RelayConnectionKey key, String errorMsg)?
  onNegErr;

  /// Handler for CLOSED messages that end a NIP-77 negotiation
  void Function(String subscriptionId, RelayConnectionKey key, String? message)?
  onNegClosed;

  /// nostr transport factory, to create new transports (usually websocket)
  final NostrTransportFactory nostrTransportFactory;

  /// factory for creating additional data for the engine
  final EngineAdditionalDataFactory? engineAdditionalDataFactory;

  /// Are reconnects allowed when a connection drops?
  bool allowReconnectRelays = true;

  /// stream controller for relay updates
  final _relayUpdatesStreamController =
      BehaviorSubject<List<RelayConnectivity>>();

  /// stream of connection updates, used to notify connectivity changes, latest
  /// value is cached. A relay can hold several connections, so this cannot be
  /// indexed by url; group by [RelayConnectivity.url] if you need to.
  Stream<List<RelayConnectivity>> get relayConnectivityChanges =>
      _relayUpdatesStreamController.stream;

  /// Creates a new relay manager.
  RelayManager({
    required this.globalState,
    required this.nostrTransportFactory,
    this._accounts,
    this.engineAdditionalDataFactory,
    List<String>? bootstrapRelays,
    allowReconnect = true,
    this.authCallbackTimeout = RequestDefaults.DEFAULT_AUTH_CALLBACK_TIMEOUT,
    this.authChallengeTimeout = RequestDefaults.DEFAULT_AUTH_CHALLENGE_TIMEOUT,
    this.authHandler,
    this._relayInfoRepo,
  }) {
    allowReconnectRelays = allowReconnect;
    _connectSeedRelays(urls: bootstrapRelays ?? DEFAULT_BOOTSTRAP_RELAYS);
  }

  void updateRelayConnectivity() {
    _relayUpdatesStreamController.add(globalState.relays.values.toList());
  }

  /// This will initialize the manager with bootstrap relays.
  /// If you don't give any, will use some predefined
  Future<void> _connectSeedRelays({
    Iterable<String> urls = DEFAULT_BOOTSTRAP_RELAYS,
  }) async {
    List<String> bootstrapRelays = [];
    for (String url in urls) {
      String? clean = cleanRelayUrl(url);
      if (clean != null) {
        bootstrapRelays.add(clean);
      }
    }
    if (bootstrapRelays.isEmpty) {
      bootstrapRelays = DEFAULT_BOOTSTRAP_RELAYS;
    }
    await Future.wait(
      urls
          .map(
            (url) => connectRelay(
              dirtyUrl: url,
              connectionSource: ConnectionSource.seed,
            ),
          )
          .toList(),
    ).whenComplete(() {
      if (!_seedRelaysCompleter.isCompleted) {
        _seedRelaysCompleter.complete();
      }
    });
  }

  /// Returns a list of fully connected relays, excluding connecting ones.
  /// DO NOT USE THIS FOR CHECKING A SINGLE RELAY, use [isRelayConnected] INSTEAD
  List<RelayConnectivity> get connectedRelays => globalState.relays.values
      .where((connectivity) => connectivity.isConnected)
      .toList();

  /// Connected connections bound to nobody, one per relay at most.
  ///
  /// Engines pick relays, not identities: sending on every connection of a
  /// relay would duplicate the request, and sending on a bound one would make
  /// it attributable. An identity is added later, by the re-route, and only on
  /// the relays that ask for one.
  List<RelayConnectivity> get connectedAnonymousRelays => globalState
      .relays
      .values
      .where((connectivity) => connectivity.key.isAnonymous)
      .where((connectivity) => connectivity.isConnected)
      .toList();

  /// checks if a relay is connected, avoid using this
  bool isRelayConnected(String url) =>
      isConnectionOpen(RelayConnectionKey.anonymous(url));

  /// checks if a relay is connecting
  bool isRelayConnecting(String url) =>
      isConnectionConnecting(RelayConnectionKey.anonymous(url));

  /// checks if the connection identified by [key] is open
  bool isConnectionOpen(RelayConnectionKey key) =>
      globalState.relays[key]?.relayTransport?.isOpen() ?? false;

  /// checks if the connection identified by [key] is connecting
  bool isConnectionConnecting(RelayConnectionKey key) {
    final relay = globalState.relays[key]?.relay;
    return relay != null && relay.connecting;
  }

  Future<bool> _waitForTransportOpen(
    NostrTransport transport, {
    required int timeoutSeconds,
    bool Function()? keepWaiting,
  }) async {
    final deadline = DateTime.now().add(Duration(seconds: timeoutSeconds));

    while (DateTime.now().isBefore(deadline)) {
      if (keepWaiting?.call() == false) return false;
      if (transport.isOpen()) {
        return true;
      }

      try {
        await transport.ready.timeout(const Duration(milliseconds: 250));
      } catch (_) {
        // keep polling isOpen() until the overall timeout expires
      }

      if (keepWaiting?.call() == false) return false;
      if (transport.isOpen()) {
        return true;
      }

      await Future<void>.delayed(const Duration(milliseconds: 50));
    }

    return transport.isOpen();
  }

  /// Connects to a relay to the relay pool.
  /// Returns a tuple with the first element being a boolean indicating success \\
  /// and the second element being a string with the error message if any.
  ///
  /// [failFast] gives up at the first error the transport reports, instead of
  /// letting it retry until [connectTimeout].
  Future<Tuple<bool, String>> connectRelay({
    required String dirtyUrl,
    required ConnectionSource connectionSource,
    String? authPubkey,
    int connectTimeout = DEFAULT_WEB_SOCKET_CONNECT_TIMEOUT,
    bool failFast = false,
  }) async {
    String? url = cleanRelayUrl(dirtyUrl);
    if (url == null) {
      updateRelayConnectivity();
      return Tuple(false, "unclean url");
    }
    if (globalState.blockedRelays.contains(url)) {
      updateRelayConnectivity();
      return Tuple(false, "relay is blocked");
    }

    final connectionKey = authPubkey == null
        ? RelayConnectionKey.anonymous(url)
        : RelayConnectionKey.authenticated(url, authPubkey);

    if (isConnectionOpen(connectionKey)) {
      Logger.log.t(() => "relay already connected: $connectionKey");
      updateRelayConnectivity();
      return Tuple(true, "");
    }

    if (isConnectionConnecting(connectionKey) ||
        _connectReadyCompleters.containsKey(connectionKey)) {
      Logger.log.t(() => "relay is already connecting: $connectionKey");
      final inFlightConnect = _connectReadyCompleters[connectionKey];
      if (inFlightConnect != null) {
        final result = await inFlightConnect.future;
        updateRelayConnectivity();
        return result;
      }
      updateRelayConnectivity();
      return Tuple(false, "relay is still connecting");
    }
    RelayConnectivity? relayConnectivity = globalState.relays[connectionKey];
    final connectCompleter = Completer<Tuple<bool, String>>();
    _connectReadyCompleters[connectionKey] = connectCompleter;
    NostrTransport? transport;
    bool ownsTransport() =>
        transport != null &&
        identical(globalState.relays[connectionKey], relayConnectivity) &&
        identical(relayConnectivity?.relayTransport, transport);
    // the transport retries a failed connect on its own and only reports why
    // through onDisconnect, so this is what tells a refusal from a timeout
    Object? transportError;
    Object? failure;

    try {
      if (relayConnectivity == null) {
        relayConnectivity = RelayConnectivity<T>(
          key: connectionKey,
          relay: Relay(url: url, connectionSource: connectionSource),
          specificEngineData: engineAdditionalDataFactory?.call(),
        );
        globalState.relays[connectionKey] = relayConnectivity;
      }

      relayConnectivity.relay.tryingToConnect();

      Logger.log.i(() => "connecting to relay $dirtyUrl");

      // a fresh socket for a key we may already know: nothing the previous one
      // authenticated carries over
      _forgetAuthState(connectionKey);
      // A disconnected transport may still own reconnect timers and listeners.
      // Retire it before replacement or it can later open an untracked socket.
      await relayConnectivity.close();
      if (!identical(globalState.relays[connectionKey], relayConnectivity)) {
        throw StateError(
          'Connection was removed while replacing its transport',
        );
      }
      transport = nostrTransportFactory(
        url,
        onReconnect: () {
          if (!ownsTransport()) return;
          // the relay accepted our AUTH on the socket that just died, not on
          // this one; the binding survives, the authentication does not
          _forgetAuthState(connectionKey);
          reSubscribeInFlightSubscriptions(relayConnectivity!);
          updateRelayConnectivity();
        },
        onDisconnect: (code, error, reason) {
          if (!ownsTransport()) return;
          transportError = error ?? transportError;
          relayConnectivity!.stats.connectionErrors++;
          // the transport reconnects under us and keeps its message stream
          // open, so this is the only notice we get that the socket the relay
          // authenticated died
          _forgetAuthState(connectionKey);
          // the requests died with that socket too; onReconnect replays them
          relayConnectivity.stats.openRequestIds.clear();
          updateRelayConnectivity();
        },
      );
      relayConnectivity.relayTransport = transport;
      // Start listening immediately so we don't miss early frames such as
      // relay AUTH challenges that may arrive before the transport reports
      // itself fully open.
      _startListeningToSocket(relayConnectivity);
      final opened = await _waitForTransportOpen(
        transport,
        timeoutSeconds: connectTimeout,
        keepWaiting: () =>
            ownsTransport() && !(failFast && transportError != null),
      );
      if (!opened || !ownsTransport()) {
        throw TimeoutException(
          "Future not completed",
          Duration(seconds: connectTimeout),
        );
      }

      Logger.log.i(() => "connected to relay: $url");
      relayConnectivity.relay.succeededToConnect();
      relayConnectivity.stats.connections++;
      final connected = Tuple(true, "");
      if (!connectCompleter.isCompleted) {
        connectCompleter.complete(connected);
      }
      if (identical(_connectReadyCompleters[connectionKey], connectCompleter)) {
        _connectReadyCompleters.remove(connectionKey);
      }
      updateRelayConnectivity();
      return connected;
    } catch (e) {
      failure = transportError ?? e;
      Logger.log.e(() => "!! could not connect to $url -> $failure");
      try {
        if (transport == null ||
            identical(relayConnectivity!.relayTransport, transport)) {
          await relayConnectivity!.close();
        } else {
          await transport.close();
        }
      } catch (closeError) {
        Logger.log.w(() => "Error retiring transport for $url: $closeError");
      }
    }
    final failedConnectivity = relayConnectivity;
    if (failedConnectivity != null) {
      failedConnectivity.relay.failedToConnect();
      failedConnectivity.stats.connectionErrors++;
    }
    final failed = Tuple(false, "could not connect to $url: $failure");
    if (!connectCompleter.isCompleted) {
      connectCompleter.complete(failed);
    }
    if (identical(_connectReadyCompleters[connectionKey], connectCompleter)) {
      _connectReadyCompleters.remove(connectionKey);
    }
    updateRelayConnectivity();
    return failed;
  }

  /// Reconnects the anonymous connection to a relay, if it is closed.
  Future<bool> reconnectRelay(
    String url, {
    required ConnectionSource connectionSource,
    bool force = false,
  }) => reconnectConnection(
    RelayConnectionKey.anonymous(url),
    connectionSource: connectionSource,
    force: force,
  );

  /// Reconnects the connection identified by [key], if it is closed. An
  /// authenticated connection comes back authenticated or not at all.
  ///
  /// [as] is the identity to open a bound connection as, for a caller that has
  /// it in hand. Without it the account is looked up, which only works for a
  /// registered one.
  Future<bool> reconnectConnection(
    RelayConnectionKey key, {
    required ConnectionSource connectionSource,
    bool force = false,
    Account? as,
    TimeoutPausable? pausing,
  }) async {
    final inFlightConnect = _connectReadyCompleters[key];
    if (inFlightConnect != null) {
      final connected = (await inFlightConnect.future).first;
      updateRelayConnectivity();
      return connected;
    }

    RelayConnectivity? relayConnectivity = globalState.relays[key];
    if (relayConnectivity != null && relayConnectivity.relayTransport != null) {
      try {
        final opened = await _waitForTransportOpen(
          relayConnectivity.relayTransport!,
          timeoutSeconds: DEFAULT_WEB_SOCKET_CONNECT_TIMEOUT,
        );
        if (opened && relayConnectivity.relayTransport!.isOpen()) {
          updateRelayConnectivity();
          return true;
        }
      } catch (error) {
        Logger.log.e(() => "error connecting to $key: $error");
      }
    }
    if (relayConnectivity == null ||
        relayConnectivity.relayTransport == null ||
        !relayConnectivity.relayTransport!.isOpen()) {
      if (!force &&
          (relayConnectivity != null &&
              !relayConnectivity.relay.wasLastConnectTryLongerThanSeconds(
                FAIL_RELAY_CONNECT_TRY_AFTER_SECONDS,
              ))) {
        // don't try too often
        updateRelayConnectivity();
        return false;
      }

      if (!key.isAnonymous) {
        final account = as ?? _accountFor(key);
        if (account == null) {
          Logger.log.w(() => "No account left to reconnect $key");
          return false;
        }
        final bound = await openConnectionAs(
          key.url,
          account,
          connectionSource: connectionSource,
          pausing: pausing,
        );
        return bound.first != null;
      }

      if (!(await connectRelay(
        dirtyUrl: key.url,
        connectionSource: connectionSource,
      )).first) {
        // could not connect
        return false;
      }
      relayConnectivity = globalState.relays[key];
      if (relayConnectivity == null ||
          relayConnectivity.relayTransport == null ||
          !relayConnectivity.relayTransport!.isOpen()) {
        // web socket is not open
        return false;
      }
    }
    return true;
  }

  /// Closes and clears only transport-scoped state of every connection to
  /// [url], while keeping the entries and relay-scoped metadata in memory.
  Future<void> resetTransport(String url) async {
    await Future.wait(_connectionKeysForRelay(url).map(resetConnection));
  }

  /// Closes and clears only transport-scoped state of one connection, while
  /// keeping its entry and relay-scoped metadata in memory.
  Future<void> resetConnection(RelayConnectionKey key) async {
    final connectivity = globalState.relays[key];
    if (connectivity != null) {
      Logger.log.d(() => "Resetting transport for $key...");
      connectivity.relay.failedToConnect();
      _forgetAuthState(key);
      await connectivity.close();
      _endAuthRetriesLeftBehind(key);
      updateRelayConnectivity();
    }
  }

  /// every connection currently held towards [url]
  List<RelayConnectionKey> _connectionKeysForRelay(String url) {
    final relayUrl = RelayConnectionKey.anonymous(url).url;
    return globalState.relays.keys.where((key) => key.url == relayUrl).toList();
  }

  /// Reconnects all given relays
  Future<void> reconnectRelays(Iterable<String> urls) async {
    final startTime = DateTime.now();
    Logger.log.d(() => "connecting ${urls.length} relays in parallel");
    List<bool> connected = await Future.wait(
      urls.map(
        (url) => reconnectRelay(
          url,
          connectionSource: ConnectionSource.explicit,
          force: true,
        ),
      ),
    );
    final endTime = DateTime.now();
    final duration = endTime.difference(startTime);
    Logger.log.d(
      () =>
          "CONNECTED ${connected.where((element) => element).length} , ${connected.where((element) => !element).length} FAILED, took ${duration.inMilliseconds} ms",
    );
  }

  /// Puts back on [relayConnectivity] what the socket it replaces still owed us:
  /// its subscriptions, and the queries that never got their EOSE.
  void reSubscribeInFlightSubscriptions(RelayConnectivity relayConnectivity) {
    final transport = relayConnectivity.relayTransport;
    if (transport == null || !transport.isOpen()) {
      return;
    }

    globalState.inFlightRequests.forEach((key, state) {
      // the concurrency check files a request under its filter hash as well,
      // and one request must not go back up once per alias
      if (key != state.id) {
        return;
      }
      state.requests.values
          // by connection, not by relay: replaying a bound request on the
          // anonymous socket gets it refused, and replaying an anonymous one on
          // a bound socket makes it attributable. An entry the relay already
          // refused stays refused, replaying it only retriggers the re-route,
          // unless it was refused for an authentication that never landed.
          .where(
            (req) =>
                req.key == relayConnectivity.key &&
                (!req.receivedClosed || req.retryingAuth) &&
                // a query is over once this connection answered EOSE, while a
                // subscription outlives its EOSE and has to go back up
                (state.isSubscription || !req.receivedEOSE),
          )
          .forEach((req) => _sendRequest(relayConnectivity, state.id, req));
    });
  }

  /// Writes [data] and tells whether it reached the transport
  bool _sendRaw(
    RelayConnectivity relayConnectivity,
    NostrTransport transport,
    dynamic data,
  ) {
    if (!identical(relayConnectivity.relayTransport, transport) ||
        !transport.isOpen()) {
      Logger.log.t(
        () =>
            "skip send to ${relayConnectivity.url}: transport changed or closed",
      );
      return false;
    }
    transport.send(data);
    Logger.log.d(() => "send message to ${relayConnectivity.url}: $data");
    return true;
  }

  /// Sends a [ClientMsg] and surfaces transport churn/closed-socket failures to
  /// the caller instead of silently dropping the write.
  Future<void> sendOrThrow(
    RelayConnectivity relayConnectivity,
    ClientMsg msg,
  ) async {
    NostrTransport? transport = relayConnectivity.relayTransport;
    if (transport == null) {
      throw StateError("relay not connected: ${relayConnectivity.url}");
    }

    await transport.ready;

    if (!identical(relayConnectivity.relayTransport, transport) ||
        !transport.isOpen()) {
      transport = relayConnectivity.relayTransport;
      if (transport == null) {
        throw StateError(
          "transport changed while waiting for ${relayConnectivity.url}",
        );
      }

      await transport.ready;

      if (!identical(relayConnectivity.relayTransport, transport) ||
          !transport.isOpen()) {
        throw StateError(
          "transport changed while waiting for ${relayConnectivity.url}",
        );
      }
    }

    final String encodedMsg = jsonEncode(msg.toJson());
    if (!identical(relayConnectivity.relayTransport, transport) ||
        !transport.isOpen()) {
      throw StateError(
        "transport closed before send: ${relayConnectivity.url}",
      );
    }
    if (_sendRaw(relayConnectivity, transport, encodedMsg)) {
      _countRequest(relayConnectivity, msg);
    }
  }

  /// Keeps the open requests of a connection on the connection that carries
  /// them: a REQ re-routed to another one is not accounted here.
  void _countRequest(RelayConnectivity relayConnectivity, ClientMsg msg) {
    final id = msg.id;
    if (id == null) {
      return;
    }
    if (msg.type == ClientMsgType.kReq) {
      relayConnectivity.stats.openRequestIds.add(id);
      for (final waiter
          in _requestSentWaiters.remove(id) ?? <Completer<void>>{}) {
        waiter.complete();
      }
    } else if (msg.type == ClientMsgType.kClose) {
      relayConnectivity.stats.openRequestIds.remove(id);
    }
  }

  /// Waits until a REQ with [id] is sent on a connected relay.
  Future<void> waitForRequestSent(String id, Duration timeout) async {
    if (globalState.relays.values.any(
      (relay) => relay.isConnected && relay.stats.openRequestIds.contains(id),
    )) {
      return;
    }
    final waiter = Completer<void>();
    _requestSentWaiters.putIfAbsent(id, () => {}).add(waiter);
    try {
      await waiter.future.timeout(
        timeout,
        onTimeout: () => throw TimeoutException(
          'NWC response subscription was not sent',
          timeout,
        ),
      );
    } finally {
      final waiters = _requestSentWaiters[id];
      waiters?.remove(waiter);
      if (waiters != null && waiters.isEmpty) _requestSentWaiters.remove(id);
    }
  }

  /// sends a [ClientMsg] to relay transport sink, throw an error if relay not connected
  void send(RelayConnectivity relayConnectivity, ClientMsg msg) {
    unawaited(
      sendOrThrow(relayConnectivity, msg).catchError((Object error) {
        Logger.log.t(() => "skip send to ${relayConnectivity.url}: $error");
      }),
    );
  }

  /// use this to register your request against a relay, \
  /// this is needed so the response from a relay can be tracked back
  void registerRelayRequest({
    required String reqId,
    required RelayConnectionKey connectionKey,
    required List<Filter> filters,
  }) {
    // new tracking, existing one does not get overwritten but gets the filters
    globalState.inFlightRequests[reqId]!.registerRequest(
      connectionKey,
      filters,
    );
  }

  /// use this to register your broadcast against a relay, \
  /// this is needed so the response from a relay can be tracked back
  void registerRelayBroadcast({
    required BroadcastState broadcastState,
    required String relayUrl,
    required Nip01Event eventToPublish,
  }) {
    // Store the event for potential retries on auth-required
    broadcastState.event ??= eventToPublish;

    // new tracking
    if (broadcastState.broadcasts[relayUrl] == null) {
      broadcastState.broadcasts[relayUrl] = RelayBroadcastResponse(
        relayUrl: relayUrl,
      );
    } else {
      // do not overwrite
      Logger.log.w(
        () =>
            "registerRelayBroadcast: relay broadcast already registered for ${eventToPublish.id} $relayUrl, skipping",
      );
    }
  }

  /// use this to signal a failed broadcast
  void failBroadcast(BroadcastState broadcastState, String relay, String msg) {
    if (broadcastState.networkController.isClosed) {
      Logger.log.w(
        () =>
            "Ignoring late failed broadcast for ${broadcastState.event?.id} on $relay because the broadcast controller is already closed",
      );
      return;
    }

    broadcastState.networkController.add(
      RelayBroadcastResponse(
        relayUrl: relay,
        okReceived: false,
        broadcastSuccessful: false,
        msg: msg,
      ),
    );
  }

  void _startListeningToSocket(RelayConnectivity relayConnectivity) {
    final transport = relayConnectivity.relayTransport;
    relayConnectivity.listen(
      (message) {
        if (!identical(
              globalState.relays[relayConnectivity.key],
              relayConnectivity,
            ) ||
            !identical(relayConnectivity.relayTransport, transport)) {
          return;
        }
        _handleIncomingMessage(message, relayConnectivity);
      },
      onError: (error) {
        if (!identical(
              globalState.relays[relayConnectivity.key],
              relayConnectivity,
            ) ||
            !identical(relayConnectivity.relayTransport, transport)) {
          return;
        }
        Logger.log.e(() => "onError ${relayConnectivity.url} on listen $error");
        relayConnectivity.stats.connectionErrors++;
        _handleTransportGone(relayConnectivity, transport);
      },
      onDone: () {
        Logger.log.t(
          () =>
              "onDone ${relayConnectivity.url} on listen (close: ${relayConnectivity.relayTransport?.closeCode()} ${relayConnectivity.relayTransport?.closeReason()})",
        );
        _handleTransportGone(relayConnectivity, transport);
      },
    );
  }

  /// Cleans up after [transport] died and brings the connection back. Both ways
  /// a socket can end land here: an error cancels the stream subscription, so
  /// the done event that would otherwise follow never arrives.
  ///
  /// Runs once per transport, so a late event from a socket that was already
  /// replaced leaves the current one alone.
  Future<void> _handleTransportGone(
    RelayConnectivity relayConnectivity,
    NostrTransport? transport,
  ) async {
    if (!identical(
          globalState.relays[relayConnectivity.key],
          relayConnectivity,
        ) ||
        !identical(relayConnectivity.relayTransport, transport)) {
      return;
    }

    try {
      await relayConnectivity.close();
    } catch (e) {
      Logger.log.w(() => "Error closing relay ${relayConnectivity.url}: $e");
    }
    // Closing can yield while a new owner or transport takes over. Its AUTH
    // and subscriptions belong to the replacement, not this retired socket.
    if (!identical(
          globalState.relays[relayConnectivity.key],
          relayConnectivity,
        ) ||
        relayConnectivity.relayTransport != null) {
      return;
    }
    // the socket is gone, so is the AUTH the relay accepted on it
    _forgetAuthState(relayConnectivity.key);
    updateRelayConnectivity();
    // Reconnect on close. close() above nulls relayTransport, so the only
    // condition is that the relay is still tracked: deliberate closes cancel
    // the stream subscription first and never reach this handler.
    if (allowReconnectRelays &&
        globalState.relays[relayConnectivity.key] != null) {
      Logger.log.i(() => "closed ${relayConnectivity.url}. Reconnecting");
      reconnectConnection(
        relayConnectivity.key,
        connectionSource: relayConnectivity.relay.connectionSource,
      ).then((connected) {
        updateRelayConnectivity();
        if (connected) {
          reSubscribeInFlightSubscriptions(relayConnectivity);
        }
        _endAuthRetriesLeftBehind(relayConnectivity.key);
        if (!connected) {
          _endRequestsLeftBehind(relayConnectivity.key);
        }
      });
      return;
    }
    _endAuthRetriesLeftBehind(relayConnectivity.key);
    _endRequestsLeftBehind(relayConnectivity.key);
  }

  /// Gives up on the requests that were still waiting for [key] to replay them.
  /// A request the replacement socket took back has stopped retrying by now, so
  /// what is left here is what nothing will send again.
  void _endAuthRetriesLeftBehind(RelayConnectionKey key) {
    for (final state in globalState.inFlightRequests.values.toList()) {
      final request = state.requests[key];
      if (request == null || !request.retryingAuth) {
        continue;
      }
      request.retryingAuth = false;
      _checkNetworkClose(state);
    }
  }

  /// Gives up on the requests [key] still owed us once nothing will bring that
  /// connection back. They are reported as disconnected right away instead of
  /// waiting for a completion event no relay will send, or for the timeout.
  void _endRequestsLeftBehind(RelayConnectionKey key) {
    for (final state in globalState.inFlightRequests.values.toList()) {
      final request = state.requests[key];
      if (request == null ||
          request.retryingAuth ||
          request.receivedEOSE ||
          request.receivedClosed ||
          request.notSent) {
        continue;
      }
      request.connectionGone = true;
      _checkNetworkClose(state);
    }
  }

  // Track processing order per relay so EVENT/EOSE/AUTH/CLOSED ordering stays
  // correct without introducing cross-relay head-of-line blocking.
  final Map<String, Completer<void>> _lastMessageCompleters = {};

  Future<void> _handleIncomingMessage(
    dynamic message,
    RelayConnectivity relayConnectivity,
  ) async {
    final relayUrl = relayConnectivity.url;
    final previousMessage = _lastMessageCompleters[relayUrl];

    final myCompleter = Completer<void>();
    _lastMessageCompleters[relayUrl] = myCompleter;

    NostrMessageRaw nostrMsg;
    try {
      nostrMsg = await IsolateManager.instance
          .runInEncodingIsolate<String, NostrMessageRaw>(
            decodeNostrMsg,
            message,
          );
    } catch (e) {
      // Isolates not available on web
      nostrMsg = decodeNostrMsg(message);
    }

    if (previousMessage != null) {
      await previousMessage.future;
    }
    try {
      await _processDecodedMessage(nostrMsg, relayConnectivity, message);
    } finally {
      if (!myCompleter.isCompleted) {
        myCompleter.complete();
      }
      if (identical(_lastMessageCompleters[relayUrl], myCompleter)) {
        _lastMessageCompleters.remove(relayUrl);
      }
    }
  }

  Future<void> _processDecodedMessage(
    NostrMessageRaw nostrMsg,
    RelayConnectivity relayConnectivity,
    dynamic message,
  ) {
    if (nostrMsg.type == NostrMessageRawType.unknown) {
      Logger.log.w(
        () =>
            "Received non NostrMessageRaw message from ${relayConnectivity.url}: $nostrMsg",
      );
      return Future.value();
    }

    if (nostrMsg.type == NostrMessageRawType.ok) {
      final eventJson = nostrMsg.otherData;
      final String eventId = eventJson[1];
      final bool success = eventJson[2] == true;
      final String? msg = eventJson.length > 3 ? eventJson[3] : null;

      // an AUTH is only answered by the connection it was sent on
      if (_pendingAuths[eventId]?.key == relayConnectivity.key) {
        if (success) {
          Logger.log.d(() => "AUTH OK for $eventId, executing callback");
        } else {
          Logger.log.e(() => "AUTH failed for $eventId: $msg");
        }
        _resolvePendingAuth(eventId, success);
        return Future.value();
      }

      //nip 20 used to notify clients if an EVENT was successful
      if (!success) {
        Logger.log.e(() => "NOT OK from ${relayConnectivity.url}: $eventJson");
      }
      _routeBroadcastOk(eventId, relayConnectivity, success, msg ?? '');
      return Future.value();
    }
    if (nostrMsg.type == NostrMessageRawType.notice) {
      final eventJson = nostrMsg.otherData;
      final noticeMsg = eventJson[1] as String? ?? '';
      Logger.log.w(() => "NOTICE from ${relayConnectivity.url}: $noticeMsg");
      _logActiveRequests();

      // Check if this is a negentropy-related error
      // Look for various patterns relays might use to reject NEG commands
      final noticeLower = noticeMsg.toLowerCase();
      final isNegentropyError =
          noticeLower.contains('negentropy') ||
          noticeLower.contains('neg-') ||
          noticeLower.contains('unsupported') ||
          noticeLower.contains('unknown command') ||
          noticeLower.contains('not implemented') ||
          noticeLower.contains('nip-77');

      if (isNegentropyError) {
        // Fail all in-flight negotiations for this relay
        final relayUrl = relayConnectivity.url;
        final toRemove = <String>[];
        for (final entry in globalState.inFlightNegotiations.entries) {
          if (entry.value.relayUrl == relayUrl) {
            entry.value.completeWithError(
              Exception('Relay does not support NIP-77: $noticeMsg'),
            );
            toRemove.add(entry.key);
          }
        }
        for (final key in toRemove) {
          globalState.inFlightNegotiations.remove(key);
        }
      }
    } else if (nostrMsg.type == NostrMessageRawType.event) {
      _handleIncomingEvent(
        nostrMsg,
        relayConnectivity,
        message.toString().codeUnits.length,
      );
      // Logger.log.t(()=>"EVENT from ${relayConnectivity.url}: $eventJson");
    } else if (nostrMsg.type == NostrMessageRawType.eose) {
      final eventJson = nostrMsg.otherData;
      Logger.log.d(() => "EOSE from ${relayConnectivity.url}: ${eventJson[1]}");
      _handleEOSE(eventJson, relayConnectivity);
    } else if (nostrMsg.type == NostrMessageRawType.closed) {
      final eventJson = nostrMsg.otherData;
      Logger.log.w(
        () =>
            " CLOSED subscription url: ${relayConnectivity.url} id: ${eventJson[1]} msg: ${eventJson.length > 2 ? eventJson[2] : ''}",
      );
      _handleClosed(eventJson, relayConnectivity);
    }
    if (nostrMsg.type == NostrMessageRawType.auth) {
      final eventJson = nostrMsg.otherData;
      // nip 42 used to send authentication challenges
      final challenge = eventJson[1];
      Logger.log.d(
        () => "AUTH challenge from ${relayConnectivity.key}: $challenge",
      );

      _lastChallengePerConnection[relayConnectivity.key] = challenge;

      final waiter = _challengeWaiters.remove(relayConnectivity.key);
      if (waiter != null && !waiter.isCompleted) {
        waiter.complete(challenge);
      }

      // an anonymous connection never answers a challenge: signing here would
      // bind it to an identity nobody asked for, and every request already on
      // it would become attributable. A bound one answers as soon as it can.
      if (!relayConnectivity.key.isAnonymous) {
        unawaited(authenticateConnection(relayConnectivity.key));
      }
      return Future.value();
    }
    if (nostrMsg.type == NostrMessageRawType.negMsg) {
      final msgData = nostrMsg.otherData;
      if (msgData.length >= 3 && onNegMsg != null) {
        final subscriptionId = msgData[1] as String;
        final payload = msgData[2] as String;
        onNegMsg!(subscriptionId, relayConnectivity.key, payload);
      }
      return Future.value();
    }
    if (nostrMsg.type == NostrMessageRawType.negErr) {
      final msgData = nostrMsg.otherData;
      if (msgData.length >= 3 && onNegErr != null) {
        final subscriptionId = msgData[1] as String;
        final errorMsg = msgData[2] as String;
        onNegErr!(subscriptionId, relayConnectivity.key, errorMsg);
      }
      return Future.value();
    }
    return Future.value();
    //
    // if (eventJson[0] == 'COUNT') {
    //   log("COUNT: ${eventJson[1]}");
    //   // nip 45 used to send requested event counts to clients
    //   return;
    // }
  }

  /// Opens the connection towards [url] bound to [account]. The binding says
  /// which identity this socket may ever assume, not that it is already
  /// authenticated: relays are free to send their challenge whenever they want,
  /// and some only send it once a request needs it.
  ///
  /// A new binding is first put to [authHandler], with [pausing] paused while
  /// it decides. A connection that already exists was agreed to when it was
  /// first opened, so reconnecting it does not ask again.
  ///
  /// [failFast] works as in [connectRelay].
  ///
  /// Returns a tuple with the first element being the connection, null when it
  /// could not be opened, and the second element being the reason of that
  /// failure, empty on success.
  Future<Tuple<RelayConnectivity?, String>> openConnectionAs(
    String url,
    Account account, {
    ConnectionSource connectionSource = ConnectionSource.explicit,
    int connectTimeout = DEFAULT_WEB_SOCKET_CONNECT_TIMEOUT,
    bool failFast = false,
    TimeoutPausable? pausing,
  }) async {
    if (!account.signer.canSign()) {
      Logger.log.w(() => "Cannot bind a connection to ${account.pubkey}");
      return Tuple(null, "${account.pubkey} cannot sign");
    }
    final key = RelayConnectionKey.authenticated(url, account.pubkey);
    if (globalState.relays[key] == null &&
        !await _consent(key, pausing: pausing)) {
      Logger.log.d(() => "Not allowed to open $key");
      return Tuple(null, "not allowed to authenticate as ${account.pubkey}");
    }
    _boundAccounts[key] = account;

    if (isConnectionOpen(key)) {
      return Tuple(globalState.relays[key], "");
    }

    final connected = await connectRelay(
      dirtyUrl: url,
      connectionSource: connectionSource,
      authPubkey: account.pubkey,
      connectTimeout: connectTimeout,
      failFast: failFast,
    );
    final connectivity = globalState.relays[key];
    if (!connected.first || connectivity == null) {
      final reason = connected.first ? _connectionRemoved : connected.second;
      Logger.log.w(() => "Could not open $key: $reason");
      return Tuple(null, reason);
    }
    return Tuple(connectivity, "");
  }

  Future<bool> _consent(
    RelayConnectionKey key, {
    TimeoutPausable? pausing,
  }) async {
    final handler = authHandler;
    if (handler == null) {
      return true;
    }
    var asking = _consents[key];
    if (asking == null) {
      final question = _ask(handler, key);
      _consents[key] = asking = question;
      question.whenComplete(() {
        if (identical(_consents[key], question)) {
          _consents.remove(key);
        }
      });
    }
    pausing?.pauseTimeout();
    try {
      return await asking;
    } finally {
      pausing?.resumeTimeout();
    }
  }

  Future<bool> _ask(AuthHandler handler, RelayConnectionKey key) async {
    try {
      return await handler(key.url, key.pubkey!);
    } catch (error, stackTrace) {
      Logger.log.w(
        () => "AuthHandler failed for $key",
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// The connection [state] must go out on towards the relay an engine picked.
  ///
  /// [picked] is that relay's anonymous connection, which is how engines
  /// discover relays. A request that requires an identity gets its own bound
  /// connection instead, opened if it is not there yet. Null means the request
  /// must not be sent to that relay at all: falling back to [picked] is exactly
  /// what the caller ruled out.
  Future<RelayConnectivity?> connectionForRequest(
    RequestState state,
    RelayConnectivity picked, {
    ConnectionSource connectionSource = ConnectionSource.explicit,
  }) async {
    final auth = state.request.auth;
    if (auth is! AuthPolicyRequire) {
      return picked;
    }
    if (!auth.account.signer.canSign()) {
      Logger.log.w(
        () => "${state.id} requires ${auth.account.pubkey}, which cannot sign",
      );
      return null;
    }
    final bound = await openConnectionAs(
      picked.url,
      auth.account,
      connectionSource: connectionSource,
      pausing: state,
    );
    return bound.first;
  }

  /// The connection a broadcast under [auth] must go out on towards [url],
  /// opening it when it is not there yet.
  ///
  /// Returns a tuple with the first element being the connection, null when
  /// nothing may be sent, and the second element being the reason of that
  /// failure, empty on success.
  ///
  /// Mirrors [connectionForRequest] for the write path, and owns the connecting
  /// too: a broadcast that requires an identity must not even open the
  /// anonymous connection, because a socket we opened is one the relay saw,
  /// whether or not anything was sent on it.
  ///
  /// A relay gets [connectTimeout] seconds to open, unless the transport
  /// reports an error first.
  Future<Tuple<RelayConnectivity?, String>> connectionForBroadcast(
    String url,
    AuthPolicy? auth, {
    ConnectionSource connectionSource = ConnectionSource.broadcastSpecific,
    int connectTimeout = BROADCAST_CONNECT_TIMEOUT,
    TimeoutPausable? pausing,
  }) async {
    if (auth is AuthPolicyRequire) {
      if (!auth.account.signer.canSign()) {
        Logger.log.w(
          () => "Broadcast requires ${auth.account.pubkey}, which cannot sign",
        );
        return Tuple(null, "${auth.account.pubkey} cannot sign");
      }
      return openConnectionAs(
        url,
        auth.account,
        connectionSource: connectionSource,
        connectTimeout: connectTimeout,
        failFast: true,
        pausing: pausing,
      );
    }

    if (!isRelayConnected(url)) {
      final connected = await connectRelay(
        dirtyUrl: url,
        connectionSource: connectionSource,
        connectTimeout: connectTimeout,
        failFast: true,
      );
      if (!connected.first) {
        Logger.log.w(() => "Could not connect to $url: ${connected.second}");
        return Tuple(null, connected.second);
      }
    }
    final connectivity = getRelayConnectivity(url);
    return Tuple(connectivity, connectivity == null ? _connectionRemoved : "");
  }

  /// The account [key] authenticates as. A registered account wins, because
  /// [AuthAccounts] owns its signer's lifetime; otherwise it is the one the caller
  /// handed to [AuthPolicy], which never had to be registered. Both carry
  /// [RelayConnectionKey.pubkey], so this only picks a signer, never an
  /// identity.
  Account? _accountFor(RelayConnectionKey key) =>
      _accounts?.accounts[key.pubkey] ?? _boundAccounts[key];

  /// Waits for the AUTH challenge of [key]. Only call this once something has
  /// asked for authentication, otherwise a relay that only challenges on demand
  /// would never answer. Returns null if it never arrives.
  Future<String?> _awaitChallenge(RelayConnectionKey key) async {
    final stored = _lastChallengePerConnection[key];
    if (stored != null) {
      return stored;
    }
    final waiter = _challengeWaiters.putIfAbsent(key, Completer<String>.new);
    try {
      return await waiter.future.timeout(authChallengeTimeout);
    } catch (_) {
      if (identical(_challengeWaiters[key], waiter)) {
        _challengeWaiters.remove(key);
      }
      Logger.log.w(() => "No AUTH challenge from $key");
      return null;
    }
  }

  int _generationOf(RelayConnectionKey key) => _transportGenerations[key] ?? 0;

  /// Drops everything authentication built on [key]'s current transport and
  /// moves the connection to its next generation. Call this whenever the socket
  /// dies or gets replaced: what is still in flight then resolves to false
  /// instead of landing on the socket that took its place.
  void _forgetAuthState(RelayConnectionKey key) {
    _transportGenerations[key] = _generationOf(key) + 1;
    _authenticatedConnections.remove(key);
    _lastChallengePerConnection.remove(key);
    _authenticating.remove(key);

    final waiter = _challengeWaiters.remove(key);
    if (waiter != null && !waiter.isCompleted) {
      waiter.completeError(StateError("transport of $key is gone"));
    }

    final pending = _pendingAuths.entries
        .where((entry) => entry.value.key == key)
        .map((entry) => entry.key)
        .toList();
    for (final authEventId in pending) {
      _resolvePendingAuth(authEventId, false);
    }
  }

  /// Registers an AUTH event waiting for its OK. [onResult] runs once, with
  /// what the relay answered or with false if the OK never comes.
  void _registerPendingAuth({
    required String authEventId,
    required RelayConnectionKey key,
    required void Function(bool accepted) onResult,
  }) {
    _pendingAuths[authEventId] = _PendingAuth(
      key: key,
      onResult: onResult,
      timer: Timer(authCallbackTimeout, () {
        Logger.log.w(() => "AUTH callback timeout for $authEventId on $key");
        _resolvePendingAuth(authEventId, false);
      }),
    );
  }

  void _resolvePendingAuth(String authEventId, bool accepted) {
    final pending = _pendingAuths.remove(authEventId);
    if (pending == null) {
      return;
    }
    pending.timer.cancel();
    pending.onResult(accepted);
  }

  /// Answers the challenge for [key] and completes once the relay accepted the
  /// AUTH event. Concurrent callers share a single AUTH.
  Future<bool> authenticateConnection(RelayConnectionKey key) {
    if (key.isAnonymous) {
      return Future.value(false);
    }
    if (_authenticatedConnections.contains(key)) {
      return Future.value(true);
    }
    final inFlight = _authenticating[key];
    if (inFlight != null) {
      return inFlight;
    }
    final attempt = _sendAuth(key, _generationOf(key));
    _authenticating[key] = attempt;
    return attempt.whenComplete(() {
      if (identical(_authenticating[key], attempt)) {
        _authenticating.remove(key);
      }
    });
  }

  Future<bool> _sendAuth(RelayConnectionKey key, int generation) async {
    bool transportGone() => _generationOf(key) != generation;

    final connectivity = globalState.relays[key];
    final account = _accountFor(key);
    if (connectivity == null) {
      return false;
    }
    if (account == null) {
      Logger.log.w(() => "Cannot authenticate $key, no account for its pubkey");
      return false;
    }
    if (!account.signer.canSign()) {
      Logger.log.w(() => "Cannot authenticate $key, signer cannot sign");
      return false;
    }

    // the relay may send its challenge before or with the refusal, so waiting
    // is safe here: something already asked us to authenticate
    final challenge = await _awaitChallenge(key);
    if (challenge == null || transportGone()) {
      return false;
    }

    // signing throws for anything from a declined request to an unreachable
    // signer, and a caller that paused its timeout to wait for it would never
    // resume that timeout if the error escaped here
    final Nip01Event signedAuth;
    try {
      signedAuth = await account.signer.sign(
        AuthEvent(
          pubKey: account.pubkey,
          tags: [
            ["relay", key.url],
            ["challenge", challenge],
          ],
        ),
      );
    } catch (error, stackTrace) {
      Logger.log.w(
        () => "Could not sign AUTH for $key",
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
    if (transportGone()) {
      return false;
    }

    final accepted = Completer<bool>();
    _registerPendingAuth(
      authEventId: signedAuth.id,
      key: key,
      onResult: (ok) {
        if (!accepted.isCompleted) {
          accepted.complete(ok);
        }
      },
    );

    send(connectivity, ClientMsg(ClientMsgType.kAuth, event: signedAuth));
    Logger.log.d(() => "AUTH sent on $key");

    if (!await accepted.future || transportGone()) {
      return false;
    }
    _authenticatedConnections.add(key);
    return true;
  }

  /// Opens the bound connections a subscription will need, so the re-route on
  /// auth-required does not have to open a socket first.
  @Deprecated(
    'A request opens the connection it needs itself. This authenticates before '
    'any relay asked for it, revealing an identity nobody requested. It will be '
    'removed in a future version.',
  )
  void authenticateIfNeeded(String relayUrl, List<Account> accounts) {
    for (final account in accounts.where((a) => a.signer.canSign())) {
      unawaited(openConnectionAs(relayUrl, account));
    }
  }

  void _handleIncomingEvent(
    NostrMessageRaw nostrMsgRaw,
    RelayConnectivity connectivity,
    int messageSize,
  ) {
    final requestId = nostrMsgRaw.requestId!;
    final event = nostrMsgRaw.nip01Event!;

    if (globalState.inFlightRequests[requestId] == null) {
      Logger.log.w(
        () =>
            "RECEIVED EVENT from ${connectivity.url} for id $requestId, not in globalState inFlightRequests. Likely data after EOSE on a query",
      );
      return;
    }

    connectivity.stats.incStatsByNewEvent(event, messageSize);

    RequestState? state = globalState.inFlightRequests[requestId];
    if (state != null) {
      RelayRequestState? request = state.requests[connectivity.key];
      if (request == null) {
        Logger.log.w(() => "No RelayRequestState found for id $requestId");
        return;
      }

      final eventWithSources = event.copyWith(
        sources: [...event.sources, connectivity.url],
      );

      if (state.networkController.isClosed) {
        // this might happen because relays even after we send a CLOSE subscription.id, they'll still send more events
        Logger.log.t(
          () =>
              "tried to add event to an already closed STREAM ${state.request.id} ${state.request.filters}",
        );
      } else {
        state.networkController.add(eventWithSources);
      }
    }
  }

  /// handles EOSE messages
  void _handleEOSE(
    List<dynamic> eventJson,
    RelayConnectivity relayConnectivity,
  ) {
    String id = eventJson[1];
    RequestState? state = globalState.inFlightRequests[id];
    if (state != null && state.request.closeOnEOSE) {
      Logger.log.t(
        () =>
            "⛁ received EOSE from ${relayConnectivity.url} for REQ id $id, remaining requests from :${state.requests.keys} kind:${state.requests.values.first.filters.first.kinds}",
      );
      RelayRequestState? request = state.requests[relayConnectivity.key];
      if (request != null) {
        request.receivedEOSE = true;
      }

      if (state.request.closeOnEOSE) {
        _sendCloseToRelay(relayConnectivity, state.id);
        _checkNetworkClose(state);
        _logActiveRequests();
      }
    }
    return;
  }

  /// handles CLOSED messages
  void _handleClosed(
    List<dynamic> eventJson,
    RelayConnectivity relayConnectivity,
  ) {
    String id = eventJson[1];
    String? message = eventJson.length > 2 ? eventJson[2] : null;

    // a negentropy session is not a REQ: it owns its own retry and never has a
    // RequestState for the auth branch below to find
    if (globalState.inFlightNegotiations.containsKey(id)) {
      onNegClosed?.call(id, relayConnectivity.key, message);
      return;
    }

    // Check if this is an auth-required CLOSED message
    if (message != null && message.startsWith("auth-required")) {
      _handleClosedAuthRequired(id, relayConnectivity, message);
      return;
    }

    RequestState? state = globalState.inFlightRequests[id];
    if (state != null) {
      Logger.log.t(
        () =>
            "⛁ received CLOSE from ${relayConnectivity.url} for REQ id $id, remaining requests from :${state.requests.keys} kind:${state.requests.values.first.filters.first.kinds}",
      );
      RelayRequestState? request = state.requests[relayConnectivity.key];
      if (request != null) {
        _endRequestOnRelay(relayConnectivity, id, request, message);
      }

      _checkNetworkClose(state);
      _logActiveRequests();
    }
    return;
  }

  /// Sends [request] on [relayConnectivity] and tracks it as open there
  void _sendRequest(
    RelayConnectivity relayConnectivity,
    String reqId,
    RelayRequestState request,
  ) {
    request.markSent();
    send(
      relayConnectivity,
      ClientMsg(ClientMsgType.kReq, id: reqId, filters: request.filters),
    );
  }

  /// Marks what the relay itself ended with a CLOSED. It stops counting as open
  /// on that connection, and there is no CLOSE left for us to send.
  void _endRequestOnRelay(
    RelayConnectivity relayConnectivity,
    String reqId,
    RelayRequestState request,
    String? message,
  ) {
    request.markClosed(message);
    relayConnectivity.stats.openRequestIds.remove(reqId);
  }

  /// Whether [state] is still the request tracked under [reqId]. A request
  /// closed while an authentication or a connection was pending must not be
  /// sent afterwards: nothing tracks it anymore, so nothing would ever CLOSE it.
  bool _isStillInFlight(String reqId, RequestState state) =>
      identical(globalState.inFlightRequests[reqId], state);

  /// Whether [state] is still tracked, see [_isStillInFlight]. Engines must ask
  /// before sending anything they resolved across an await: a timeout or a
  /// [Requests.closeSubscription] may have ended the request in between.
  bool isStillInFlight(RequestState state) => _isStillInFlight(state.id, state);

  /// Announces a send path that has yet to work out which connection to use,
  /// so a relay answering meanwhile does not look like the only one this
  /// request ever had. Pair every call with [endPendingConnection].
  void beginPendingConnection(RequestState state) => state.pendingConnections++;

  /// Ends what [beginPendingConnection] announced, and reconsiders closing the
  /// request. A path that gave up without registering anything is the last
  /// thing that can notice: nothing else runs when a connection simply never
  /// opened.
  void endPendingConnection(RequestState state) {
    state.pendingConnections--;
    _checkNetworkClose(state);
  }

  /// Gives up on sending [state] on [key] because of [reason], tracking the
  /// request there first if it is not yet. The relay keeps its place in the
  /// outcomes as notSent and stops holding the request open, so a request none
  /// of its relays could carry ends right away.
  void failRelayRequest(
    RequestState state,
    RelayConnectionKey key,
    List<Filter> filters,
    String reason,
  ) {
    if (!isStillInFlight(state)) return;
    state.addRequest(key, filters);
    state.requests[key]!.markNotSent(reason);
    _checkNetworkClose(state);
  }

  /// Handles CLOSED auth-required.
  ///
  /// A connection is bound to at most one identity, and that binding never
  /// changes. An anonymous connection therefore hands the request over to a
  /// bound one, while a bound connection answers the challenge itself.
  void _handleClosedAuthRequired(
    String reqId,
    RelayConnectivity relayConnectivity,
    String message,
  ) {
    final state = globalState.inFlightRequests[reqId];
    if (state == null) {
      Logger.log.w(
        () => "Received CLOSED auth-required for unknown request $reqId",
      );
      return;
    }

    final key = relayConnectivity.key;
    final request = state.requests[key];
    if (request == null) {
      Logger.log.w(
        () => "Received CLOSED auth-required but no request state for $key",
      );
      return;
    }

    // whatever we do next, the relay just closed this one on this connection
    _endRequestOnRelay(relayConnectivity, reqId, request, message);

    if (!key.isAnonymous) {
      if (_authenticatedConnections.contains(key)) {
        // the relay refused us while we were authenticated as the only identity
        // this connection may ever assume, so there is nothing left to try
        Logger.log.w(() => "REQ $reqId refused on authenticated $key");
        _checkNetworkClose(state);
        return;
      }

      Logger.log.d(() => "Authenticating $key to satisfy REQ $reqId");
      state.pauseTimeout();
      request.retryingAuth = true;
      final generation = _generationOf(key);
      authenticateConnection(key).then((authenticated) {
        if (!_isStillInFlight(reqId, state)) {
          return;
        }
        state.resumeTimeout();
        if (!authenticated) {
          // an authentication that died with its socket is not a refusal: stay
          // on the retry so the replacement replays the request
          request.retryingAuth = _generationOf(key) != generation;
          _checkNetworkClose(state);
          return;
        }
        _sendRequest(relayConnectivity, reqId, request);
      });
      return;
    }

    final account = _accountForRequest(state);
    if (account == null) {
      Logger.log.w(() => "Cannot satisfy auth-required for REQ $reqId on $key");
      _checkNetworkClose(state);
      return;
    }

    final target = RelayConnectionKey.authenticated(key.url, account.pubkey);
    state.addRequest(target, request.filters);

    Logger.log.d(
      () => "AUTH required for REQ $reqId on $key, retrying on $target",
    );

    state.pauseTimeout();
    beginPendingConnection(state);
    openConnectionAs(
      key.url,
      account,
      connectionSource: relayConnectivity.relay.connectionSource,
    ).then((opened) {
      final bound = opened.first;
      try {
        if (!_isStillInFlight(reqId, state)) {
          return;
        }
        state.resumeTimeout();
        final retry = state.requests[target];
        if (retry == null) {
          return;
        }
        if (bound == null) {
          retry.markClosed(
            "auth-required: no authenticated connection could be opened",
          );
          return;
        }
        // sent without waiting for the AUTH: a relay that only challenges on
        // demand needs this request as the trigger, and the refusal that may
        // follow lands on the branch above
        _sendRequest(bound, reqId, retry);
      } finally {
        endPendingConnection(state);
      }
    });
  }

  /// Account a request authenticates as, null when it must stay unattributable.
  Account? _accountForRequest(RequestState state) =>
      accountForAuth(state.request.auth);

  /// Account [auth] authenticates as, null when it must stay unattributable.
  Account? accountForAuth(AuthPolicy? auth) {
    switch (auth) {
      case AuthPolicyNever():
        return null;
      case AuthPolicyAllow(:final account):
      case AuthPolicyRequire(:final account):
        return account.signer.canSign() ? account : null;
      case null:
        // a request that says nothing reveals nothing unless an AuthHandler is
        // there to agree to it
        return authHandler == null ? null : _loggedSigner();
    }
  }

  Account? _loggedSigner() {
    final logged = _accounts?.getLoggedAccount();
    return logged != null && logged.signer.canSign() ? logged : null;
  }

  /// Account a broadcast authenticates as, null when it must stay
  /// unattributable.
  ///
  /// A caller that named an identity gets that one, with no heuristic. Only a
  /// broadcast that said nothing prefers the event author, because gift wraps
  /// and other ephemeral-author events have no matching account, and only once
  /// an [AuthHandler] is there to agree to it.
  Account? _accountForBroadcast(BroadcastState state, Nip01Event event) {
    if (state.auth != null) {
      return accountForAuth(state.auth);
    }
    if (authHandler == null) {
      return null;
    }

    final author = _accounts?.accounts[event.pubKey];
    if (author != null && author.signer.canSign()) {
      return author;
    }
    return _loggedSigner();
  }

  /// A relay answers every EVENT it receives, and the same event can be in
  /// flight in several broadcasts. An acceptance means the relay holds the
  /// event, so it answers all of them; a refusal answers a single EVENT.
  void _routeBroadcastOk(
    String eventId,
    RelayConnectivity relayConnectivity,
    bool success,
    String msg,
  ) {
    final waiting = _broadcastsWaitingOn(eventId, relayConnectivity.url);
    if (waiting.isEmpty) {
      Logger.log.w(
        () =>
            "Received OK for broadcast $eventId from ${relayConnectivity.url} but no broadcast is waiting for it",
      );
      return;
    }

    // not an answer yet: each broadcast retries under its own auth policy
    if (!success && msg.startsWith("auth-required")) {
      for (final broadcastState in waiting) {
        _handleBroadcastAuthRequired(broadcastState, relayConnectivity);
      }
      return;
    }

    for (final broadcastState in success ? waiting : waiting.take(1)) {
      broadcastState.networkController.add(
        RelayBroadcastResponse(
          relayUrl: relayConnectivity.url,
          okReceived: true,
          broadcastSuccessful: success,
          msg: msg,
        ),
      );
    }
  }

  /// In-flight broadcasts of [eventId] sent to [relayUrl] that have no answer
  /// from it yet.
  List<BroadcastState> _broadcastsWaitingOn(String eventId, String relayUrl) {
    final states = globalState.inFlightBroadcasts[eventId] ?? const [];
    return states
        .where(
          (state) =>
              !state.networkController.isClosed &&
              state.broadcasts.values.any(
                (response) =>
                    cleanRelayUrl(response.relayUrl) == relayUrl &&
                    !response.okReceived &&
                    response.msg.isEmpty,
              ),
        )
        .toList();
  }

  /// Handles OK auth-required for a broadcast by moving the retry onto an
  /// account-bound connection, authenticating it once, and re-sending EVENT.
  /// Concurrent broadcasts share [authenticateConnection], avoiding duplicate
  /// AUTH events whose identical ids used to overwrite each other's callbacks.
  void _handleBroadcastAuthRequired(
    BroadcastState broadcastState,
    RelayConnectivity relayConnectivity,
  ) {
    final relayUrl = relayConnectivity.url;
    // the refusal of another broadcast of the same event reaches this one too
    if (broadcastState.retryingAuth.contains(relayUrl)) {
      return;
    }

    final eventToResend = broadcastState.event;
    if (eventToResend == null) {
      Logger.log.w(
        () =>
            "Received OK auth-required from $relayUrl but no event stored for the broadcast",
      );
      return;
    }
    final eventId = eventToResend.id;

    final resolved = _accountForBroadcast(broadcastState, eventToResend);

    if (resolved == null) {
      Logger.log.w(
        () =>
            "Cannot satisfy auth-required for broadcast $eventId on $relayUrl",
      );
      failBroadcast(
        broadcastState,
        relayUrl,
        'auth-required: this broadcast may not reveal an identity',
      );
      return;
    }
    final account = resolved;

    final boundKey = RelayConnectionKey.authenticated(relayUrl, account.pubkey);

    Future<void> retryOnBoundConnection() async {
      try {
        final opened = await openConnectionAs(
          relayUrl,
          account,
          connectionSource: relayConnectivity.relay.connectionSource,
          pausing: broadcastState,
        );
        final bound = opened.first;
        if (broadcastState.networkController.isClosed) {
          return;
        }
        if (bound == null) {
          failBroadcast(
            broadcastState,
            relayUrl,
            'error: auth connection failed: ${opened.second}',
          );
          return;
        }

        // Some relays challenge immediately; others only after seeing EVENT on
        // the bound socket. Trigger the latter, then the next auth-required OK
        // enters this method with the bound key and authenticates below.
        if (relayConnectivity.key != boundKey &&
            !_authenticatedConnections.contains(boundKey)) {
          await sendOrThrow(
            bound,
            ClientMsg(ClientMsgType.kEvent, event: eventToResend),
          );
          return;
        }

        final accepted = await authenticateConnection(boundKey);
        if (broadcastState.networkController.isClosed) {
          return;
        }
        if (!accepted) {
          failBroadcast(broadcastState, relayUrl, 'authentication failed');
          return;
        }
        await sendOrThrow(
          bound,
          ClientMsg(ClientMsgType.kEvent, event: eventToResend),
        );
      } catch (error, stackTrace) {
        Logger.log.e(
          () => "Broadcast auth retry failed for $eventId",
          error: error,
          stackTrace: stackTrace,
        );
        if (!broadcastState.networkController.isClosed) {
          failBroadcast(broadcastState, relayUrl, 'auth retry failed');
        }
      } finally {
        broadcastState.retryingAuth.remove(relayUrl);
      }
    }

    broadcastState.retryingAuth.add(relayUrl);
    unawaited(retryOnBoundConnection());
  }

  void _checkNetworkClose(RequestState state) {
    // a send path is still working out which connection to use, so the relays
    // registered so far are not all this request will ever have. Both branches
    // below would read that as finished
    if (state.pendingConnections > 0) {
      return;
    }

    /// received everything, close the network controller
    if (state.didAllRequestsFinish) {
      state.networkController.close();
      updateRelayConnectivity();
      return;
    }

    /// check if relays for this request are still connected
    /// if not ignore it and wait for the ones still alive to finish. A
    /// connection that was dropped entirely counts as gone too, otherwise a
    /// request left on it would wait for a socket nobody will reopen. One that
    /// is retrying its authentication is the exception: its replacement is on
    /// its way and owes it a replay.
    final myNotConnectedRelays = state.requests.keys
        .where((key) => !isConnectionOpen(key))
        .toList();

    final bool didAllRelaysFinish = state.requests.values.every(
      (element) =>
          !element.retryingAuth &&
          (element.receivedEOSE ||
              element.receivedClosed ||
              element.notSent ||
              myNotConnectedRelays.contains(element.key)),
    );

    if (didAllRelaysFinish) {
      for (final key in myNotConnectedRelays) {
        final request = state.requests[key]!;
        if (!request.receivedEOSE &&
            !request.receivedClosed &&
            !request.notSent) {
          request.connectionGone = true;
        }
      }
      state.networkController.close();
      updateRelayConnectivity();
    }
  }

  /// sends a close message on the anonymous connection to a relay
  void sendCloseToRelay(String url, String id) =>
      sendCloseToConnection(RelayConnectionKey.anonymous(url), id);

  /// sends a close message on the connection the subscription was sent on
  void sendCloseToConnection(RelayConnectionKey key, String id) {
    RelayConnectivity? connectivity = globalState.relays[key];
    if (connectivity != null) {
      _sendCloseToRelay(connectivity, id);
    }
  }

  void _sendCloseToRelay(RelayConnectivity relayConnectivity, String id) {
    try {
      send(relayConnectivity, ClientMsg(ClientMsgType.kClose, id: id));
    } catch (e) {
      Logger.log.e(() => e);
    }
  }

  void _logActiveRequests() {
    // Map<int?, int> kindsMap = {};
    Map<String?, int> namesMap = {};
    globalState.inFlightRequests.forEach((key, state) {
      // int? kind;
      // if (state.requests.isNotEmpty &&
      //     state.requests.values.first.filters.first.kinds != null &&
      //     state.requests.values.first.filters.first.kinds!.isNotEmpty) {
      //   kind = state.requests.values.first.filters.first.kinds!.first;
      // }
      // int? kindCount = kindsMap[kind];
      int? nameCount = namesMap[state.request.name];
      // kindCount ??= 0;
      // kindCount++;
      nameCount ??= 0;
      nameCount++;
      // kindsMap[kind] = kindCount;
      namesMap[state.request.name] = nameCount;
    });
    Logger.log.d(
      () =>
          "------------ IN FLIGHT REQUESTS: ${globalState.inFlightRequests.length} || $namesMap",
    );
  }

  /// Closes every connection towards [url] and forgets them
  Future<void> closeTransport(String url) async {
    await Future.wait(_connectionKeysForRelay(url).map(closeConnection));
  }

  /// Closes connections that no longer carry any tracked network work.
  ///
  /// Call this after optional subscriptions stop, for example when an app goes
  /// into the background. This is not an eviction timer: a live subscription
  /// keeps its connection even after EOSE, and authentication/reconnect work
  /// keeps the exact connection it is preparing to use.
  ///
  /// Request discovery does not yet identify every target connection. Defer
  /// pruning while such work is in progress instead of guessing its targets.
  /// Broadcasts track relay URLs rather than identities, so both anonymous and
  /// authenticated connections at an in-flight broadcast's URL are retained.
  Future<void> closeIdleConnections() async {
    var changed = false;
    try {
      for (final key in globalState.relays.keys.toList()) {
        // Re-evaluate after each asynchronous close. Another operation may
        // have claimed the next connection while the previous one was closing.
        if (_hasUnassignedConnectionWork()) break;
        if (_connectionHasWork(key)) continue;
        await closeConnection(key);
        changed = true;
      }
    } finally {
      if (changed) updateRelayConnectivity();
    }
  }

  bool _hasUnassignedConnectionWork() {
    for (final state in globalState.inFlightRequests.values) {
      if (!state.networkController.isClosed &&
          (state.pendingConnections > 0 || state.requests.isEmpty)) {
        return true;
      }
    }
    return globalState.inFlightBroadcasts.values
        .expand((states) => states)
        .any(
          (state) =>
              !state.networkController.isClosed && state.broadcasts.isEmpty,
        );
  }

  bool _connectionHasWork(RelayConnectionKey key) {
    final connectivity = globalState.relays[key];
    if (connectivity == null) return true;
    if (_connectReadyCompleters.containsKey(key) ||
        connectivity.relay.connecting ||
        (connectivity.relayTransport?.isConnecting() ?? false) ||
        _authenticating.containsKey(key) ||
        _challengeWaiters.containsKey(key) ||
        _pendingAuths.values.any((auth) => auth.key == key)) {
      return true;
    }
    for (final state in globalState.inFlightRequests.values) {
      if (state.networkController.isClosed) continue;
      final request = state.requests[key];
      if (request != null &&
          (request.retryingAuth ||
              (!request.receivedClosed &&
                  (state.isSubscription || !request.receivedEOSE)))) {
        return true;
      }
    }
    for (final state in globalState.inFlightBroadcasts.values.expand(
      (states) => states,
    )) {
      if (state.networkController.isClosed) continue;
      if (state.broadcasts.keys.any((url) => cleanRelayUrl(url) == key.url)) {
        return true;
      }
    }
    return globalState.inFlightNegotiations.values.any(
      (state) => !state.isCompleted && state.connectionKey == key,
    );
  }

  /// Closes one connection and forgets it. An entry that lost its transport, to
  /// a reset or to a failed connection attempt, is forgotten just the same:
  /// leaving it behind keeps its auth state alive and makes it reconnect.
  Future<void> closeConnection(RelayConnectionKey key) async {
    final connectivity = globalState.relays.remove(key);
    if (connectivity == null) {
      return;
    }
    Logger.log.d(() => "Disconnecting $key...");
    _boundAccounts.remove(key);
    _forgetAuthState(key);
    _endAuthRetriesLeftBehind(key);
    return connectivity.close();
  }

  /// Closes all transports
  Future<void> closeAllTransports() async {
    final keys = globalState.relays.keys.toList();
    try {
      await Future.wait(keys.map(closeConnection));
    } catch (e) {
      Logger.log.e(() => e);
    }
  }

  /// fetches relay info once per relay for the lifetime of this manager;
  /// concurrent calls share the request and failures are not cached. Returns
  /// null when no [RelayInfoRepo] is configured
  Future<RelayInfo?> getRelayInfo(String url) async {
    final repo = _relayInfoRepo;
    if (repo == null) return null;
    final key = cleanRelayUrl(url) ?? url;
    final pending = _relayInfoCache[key];
    if (pending != null) return pending;
    final fetch = _relayInfoCache[key] = repo.getRelayInfo(key);
    RelayInfo? info;
    try {
      info = await fetch;
      return info;
    } finally {
      if (info == null) _relayInfoCache.remove(key);
    }
  }

  /// return [RelayConnectivity] by url
  RelayConnectivity? getRelayConnectivity(String url) {
    return globalState.relays[RelayConnectionKey.anonymous(url)];
  }

  /// return [RelayConnectivity] of one connection, anonymous or bound
  RelayConnectivity? getConnectivity(RelayConnectionKey key) {
    return globalState.relays[key];
  }
}

dynamic decodeJson(String jsonString) {
  return json.decode(jsonString);
}

/// An AUTH event sent to a connection, waiting for the relay's OK
class _PendingAuth {
  _PendingAuth({
    required this.key,
    required this.onResult,
    required this.timer,
  });

  final RelayConnectionKey key;
  final void Function(bool accepted) onResult;
  final Timer timer;
}
