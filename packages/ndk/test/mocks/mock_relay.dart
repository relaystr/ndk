import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:math' show Random;

import 'package:bip340/bip340.dart';
import 'package:ndk/domain_layer/usecases/bunkers/models/bunker_request.dart';
import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/helpers.dart';
import 'package:ndk_core/shared/nips/nip01/key_pair.dart';
import 'package:ndk/shared/nips/nip09/deletion.dart';
import 'package:ndk_core/shared/nips/nip77/negentropy.dart';
import 'package:ndk_core/shared/nips/nip04/nip04.dart';
import 'package:ndk_core/shared/nips/nip44/nip44.dart';

class MockRelay {
  static final Random _random = Random.secure();
  static final Set<int> _reservedPorts = <int>{};

  String name;
  int? _port;
  final int? _explicitPort;
  HttpServer? server;
  Map<KeyPair, Nip65>? _nip65s;
  Map<KeyPair, Nip01Event>? textNotes;
  Map<String, Nip01Event> _contactLists = {};
  Map<String, Nip01Event> _metadatas = {};
  Map<String, Nip01Event> _nip85Assertions =
      {}; // NIP-85 assertions keyed by "author:dTag"
  final Set<Nip01Event> _storedEvents = {}; // Store received events
  final List<Nip01Event> _receivedEvents = [];

  // Track all connected clients with their subscriptions
  final Map<WebSocket, Map<String, List<Filter>>> _clientSubscriptions = {};

  // NIP-42 authentication is per connection, so it is tracked per socket
  final Map<WebSocket, Set<String>> _authenticatedPubkeys = {};

  /// every AUTH the relay accepted, kept even after the socket that sent it
  /// died, so a re-authentication can be told apart from a surviving one
  int acceptedAuths = 0;

  /// every AUTH the relay received, answered or not
  int receivedAuths = 0;

  int get connectedClientCount => _clientSubscriptions.length;

  /// subscription ids carried by connections authenticated as [pubkey]
  Set<String> subscriptionsAuthenticatedAs(String pubkey) => {
    for (final entry in _clientSubscriptions.entries)
      if (_authenticatedPubkeys[entry.key]?.contains(pubkey) ?? false)
        ...entry.value.keys,
  };

  /// every REQ received per socket, recorded even when the relay refuses it
  final Map<WebSocket, Set<String>> _requestedSubscriptions = {};

  /// the filters of every REQ received, in order, refused ones included
  final List<List<Filter>> requestedFilters = [];

  /// subscription ids that were requested on a connection which is not
  /// authenticated as [pubkey], whether or not the relay served them
  Set<String> subscriptionsRequestedOutside(String pubkey) => {
    for (final entry in _requestedSubscriptions.entries)
      if (!(_authenticatedPubkeys[entry.key]?.contains(pubkey) ?? false))
        ...entry.value,
  };

  /// every EVENT received, holding its connection's own identity set rather
  /// than a copy of it. A connection bound to an identity sends before the
  /// relay accepted its AUTH, so a snapshot taken on arrival would call a bound
  /// connection anonymous; the live set shows the AUTH that follows. Holding
  /// the set rather than the socket also outlives the socket's cleanup, so a
  /// test may assert after the connection closed.
  final List<_ReceivedEvent> _receivedEventConnections = [];

  /// ids of EVENTs carried by connections authenticated as [pubkey]
  Set<String> eventsAuthenticatedAs(String pubkey) => {
    for (final received in _receivedEventConnections)
      if (received.connectionPubkeys.contains(pubkey)) received.eventId,
  };

  /// ids of EVENTs carried by connections that were never authenticated as
  /// [pubkey]
  Set<String> eventsNotAuthenticatedAs(String pubkey) => {
    for (final received in _receivedEventConnections)
      if (!received.connectionPubkeys.contains(pubkey)) received.eventId,
  };

  /// how many live connections are authenticated as [pubkey]
  int connectionsAuthenticatedAs(String pubkey) => _authenticatedPubkeys.values
      .where((pubkeys) => pubkeys.contains(pubkey))
      .length;

  /// how many connections carried a REQ for [subscriptionId]
  ///
  /// The request pipeline adds a `:` and a suffix to the id of a request that
  /// goes to several relays, which counts too.
  int connectionsThatRequested(String subscriptionId) => _requestedSubscriptions
      .values
      .where(
        (ids) => ids.any(
          (id) => id == subscriptionId || id.startsWith('$subscriptionId:'),
        ),
      )
      .length;

  /// how many handshakes arrived while connections are held or delayed
  int heldConnections = 0;

  /// how many of the [heldConnections] were let through, opened or not
  int releasedConnections = 0;

  /// ids of every REQ received, in order, recorded before [delayResponse]
  final List<String> receivedRequestIds = [];

  /// whether a connection holds a live subscription for [subscriptionId], or
  /// for an id the request pipeline derived from it
  bool hasActiveSubscription(String subscriptionId) =>
      _clientSubscriptions.values.any(
        (subscriptions) => subscriptions.keys.any(
          (id) => id == subscriptionId || id.startsWith('$subscriptionId:'),
        ),
      );

  int get activeSubscriptionCount => _clientSubscriptions.values.fold<int>(
    0,
    (count, subscriptions) => count + subscriptions.length,
  );
  int get totalRequestedSubscriptionCount => _requestedSubscriptions.values
      .fold<int>(0, (count, subscriptions) => count + subscriptions.length);
  bool signEvents;
  bool requireAuthForRequests;
  bool requireAuthForEvents;
  bool sendAuthChallenge;

  /// what real relays do: a challenge belongs to a socket, not to the server
  bool challengePerConnection;
  bool allwaysSendBadJson;
  bool sendMalformedEvents;
  String? customWelcomeMessage;
  int? maxEventsPerRequest;
  int signEventCreatedAtOffsetSeconds;
  String? signEventContentOverride;
  List<String>? switchRelaysResult;
  List<dynamic>? lastConnectParams;
  int rejectFirstEventPublishes;
  String rejectEventMessage;

  /// when set, every REQ is answered with a CLOSED carrying this message
  String? closeRequestsMessage;

  /// when true a REQ is recorded and left unanswered, the way a relay that goes
  /// quiet on a request does
  bool silenceRequests;

  /// how many AUTH events are left unanswered, the way a relay that goes quiet
  /// in the middle of an authentication does. The next ones are answered
  int silenceFirstAuths;

  /// accept REQ messages but never answer them, neither with events nor with
  /// an EOSE, the way a relay that is alive but stuck does
  bool ignoreRequests;

  /// when true a NEG-OPEN on an unauthenticated connection is refused
  bool requireAuthForNegentropy = false;

  /// how a refused NEG-OPEN is answered. NIP-77 only names NEG-ERR, but relays
  /// that gate it behind NIP-42 often refuse it the way they refuse a REQ
  bool refuseNegentropyWithClosed = false;

  /// events the relay reconciles against, id to created_at
  final Map<String, int> negentropyItems = {};

  /// how many negentropy messages are answered before the relay goes quiet,
  /// the way a relay that stalls in the middle of a reconciliation does. Null
  /// answers them all
  int? silenceNegentropyAfter;

  /// NEG-MSG the relay sent back so far, across every session
  int negentropyAnswers = 0;

  /// every NEG-OPEN the relay received, refused ones included, kept for the
  /// whole run. A NEG-CLOSE or a socket that dies must not erase what a test
  /// is about to assert on
  final List<_ReceivedNegOpen> _negOpens = [];

  /// subscription ids of every NEG-OPEN the relay received
  List<String> get receivedNegOpens => [
    for (final negOpen in _negOpens) negOpen.subscriptionId,
  ];

  /// subscription ids of NEG-OPENs carried by connections authenticated as
  /// [pubkey]
  Set<String> negOpensAuthenticatedAs(String pubkey) => {
    for (final negOpen in _negOpens)
      if (negOpen.connectionPubkeys.contains(pubkey)) negOpen.subscriptionId,
  };

  /// subscription ids of NEG-OPENs carried by connections that were never
  /// authenticated as [pubkey]
  Set<String> negOpensNotAuthenticatedAs(String pubkey) => {
    for (final negOpen in _negOpens)
      if (!negOpen.connectionPubkeys.contains(pubkey)) negOpen.subscriptionId,
  };

  // NIP-46 Remote Signer Support
  static const int kNip46Kind = BunkerRequest.kKind;

  // Hardcoded remote signer keys
  static const String _remoteSignerPrivateKey =
      "e7158a4379e743889f8ea8cfcdf4bd904cdfde4ff8a1c545aad4590d8a3acccc";
  static const String remoteSignerPublicKey =
      "52f58988d7aaea17936581db7ff19074633557fad37f354323cea579b1025cef";
  String get url => "ws://localhost:$_port";

  static int _pickRandomPort() {
    while (true) {
      final candidate = 20000 + _random.nextInt(40000);
      if (_reservedPorts.add(candidate)) {
        return candidate;
      }
    }
  }

  static void _releaseReservedPort(int? port) {
    if (port != null) {
      _reservedPorts.remove(port);
    }
  }

  List<Nip01Event> matchingEvents(Filter filter) {
    final events = <Nip01Event>{};
    events.addAll(_storedEvents);
    if (textNotes != null) {
      events.addAll(textNotes!.values);
    }

    return events.where((event) {
      if (filter.ids != null &&
          filter.ids!.isNotEmpty &&
          !filter.ids!.contains(event.id)) {
        return false;
      }
      if (filter.authors != null &&
          filter.authors!.isNotEmpty &&
          !filter.authors!.contains(event.pubKey)) {
        return false;
      }
      if (filter.kinds != null &&
          filter.kinds!.isNotEmpty &&
          !filter.kinds!.contains(event.kind)) {
        return false;
      }
      if (filter.tags != null && filter.tags!.isNotEmpty) {
        for (final entry in filter.tags!.entries) {
          final eventValues = event.getTags(entry.key);
          if (!entry.value.any((value) => eventValues.contains(value))) {
            return false;
          }
        }
      }
      return true;
    }).toList();
  }

  List<Nip01Event> get receivedEvents => List.unmodifiable(_receivedEvents);

  MockRelay({
    required this.name,
    this._nip65s,
    this.signEvents = true,
    this.requireAuthForRequests = false,
    this.requireAuthForEvents = false,
    this.sendAuthChallenge = true,
    this.challengePerConnection = false,
    this.allwaysSendBadJson = false,
    this.sendMalformedEvents = false,
    this.customWelcomeMessage,
    this.maxEventsPerRequest,
    this.signEventCreatedAtOffsetSeconds = 0,
    this.signEventContentOverride,
    this.switchRelaysResult,
    this.rejectFirstEventPublishes = 0,
    this.rejectEventMessage = 'rate-limited: retry later',
    this.closeRequestsMessage,
    this.silenceRequests = false,
    this.silenceFirstAuths = 0,
    this.ignoreRequests = false,
    int? explicitPort,
  }) : _explicitPort = explicitPort,
       _port = explicitPort ?? _pickRandomPort();

  Future<void> startServer({
    Map<KeyPair, Nip65>? nip65s,
    Map<KeyPair, Nip01Event>? textNotes,
    Map<String, Nip01Event>? contactLists,
    Map<String, Nip01Event>? metadatas,
    Map<String, Nip01Event>? nip85Assertions,
    Duration? delayResponse,
    Duration? delayConnection,
    Future<void>? holdConnections,
  }) async {
    final myPromise = Completer<void>();

    if (nip65s != null) {
      _nip65s = nip65s;
    }
    if (textNotes != null) {
      this.textNotes = textNotes;
    }
    if (contactLists != null) {
      _contactLists = contactLists;
    }
    if (metadatas != null) {
      _metadatas = metadatas;
    }
    if (nip85Assertions != null) {
      _nip85Assertions = nip85Assertions;
    }

    HttpServer? server;
    Object? lastBindError;
    StackTrace? lastBindStackTrace;

    for (var attempt = 0; attempt < 10; attempt++) {
      try {
        server = await HttpServer.bind(
          InternetAddress.loopbackIPv4,
          _port!,
          shared: false,
        );
        break;
      } on SocketException catch (e, stackTrace) {
        lastBindError = e;
        lastBindStackTrace = stackTrace;

        if (_explicitPort != null) {
          rethrow;
        }

        _releaseReservedPort(_port);
        _port = _pickRandomPort();
      }
    }

    if (server == null) {
      Error.throwWithStackTrace(
        lastBindError ??
            StateError('Failed to bind mock relay server after retries'),
        lastBindStackTrace ?? StackTrace.current,
      );
    }

    this.server = server;
    final Stream<WebSocket> stream;
    if (delayConnection == null && holdConnections == null) {
      stream = server.transform(WebSocketTransformer());
    } else {
      // holds the handshake, not the answers: it is how a client is left with a
      // connection that is still opening
      final upgrades = StreamController<WebSocket>();
      server.listen((request) async {
        heldConnections++;
        if (delayConnection != null) await Future.delayed(delayConnection);
        if (holdConnections != null) await holdConnections;
        try {
          upgrades.add(await WebSocketTransformer.upgrade(request));
        } catch (error) {
          log('MockRelay: a held client left before its handshake: $error');
        } finally {
          releasedConnections++;
        }
      }, onDone: upgrades.close);
      stream = upgrades.stream;
    }

    // Generate challenge once for the entire server lifetime (fixes race condition on reconnect)
    final String serverChallenge = Helpers.getRandomString(10);

    stream.listen(
      (webSocket) {
        // Register this client
        _clientSubscriptions[webSocket] = {};

        // NIP-42 authentication belongs to the connection, not to the server
        final authenticatedPubkeys = _authenticatedPubkeys[webSocket] = {};

        final challenge = challengePerConnection
            ? Helpers.getRandomString(10)
            : serverChallenge;

        if (customWelcomeMessage != null) {
          _send(webSocket, customWelcomeMessage!);
        }
        if ((requireAuthForRequests || requireAuthForEvents) &&
            sendAuthChallenge) {
          _send(webSocket, jsonEncode(["AUTH", challenge]));
        }
        webSocket.listen(
          (message) async {
            if (allwaysSendBadJson) {
              _send(webSocket, '{"bad_json":,}');
              return;
            }
            if (_requestIdOf(message) case final requestId?) {
              receivedRequestIds.add(requestId);
            }
            if (delayResponse != null) {
              await Future.delayed(delayResponse);
            }
            if (message == "ping") {
              _send(webSocket, "pong");
              return;
            }
            var eventJson = json.decode(message);

            if (eventJson[0] == "AUTH") {
              receivedAuths++;
              if (silenceFirstAuths > 0) {
                silenceFirstAuths--;
                return;
              }
              Nip01Event event = Nip01EventModel.fromJson(eventJson[1]);
              bool authSuccess = false;
              if (verify(event.pubKey, event.id, event.sig!)) {
                String? relay = event.getFirstTag("relay");
                String? eventChallenge = event.getFirstTag("challenge");
                if (eventChallenge == challenge && relay == url) {
                  authenticatedPubkeys.add(event.pubKey);
                  acceptedAuths++;
                  authSuccess = true;
                }
              }

              _send(
                webSocket,
                jsonEncode([
                  "OK",
                  event.id,
                  authSuccess,
                  authSuccess ? "" : "auth-required: authentication failed",
                ]),
              );
              return;
            }
            if (eventJson[0] == "EVENT") {
              Nip01Event newEvent = Nip01EventModel.fromJson(eventJson[1]);
              if (verify(newEvent.pubKey, newEvent.id, newEvent.sig!)) {
                _receivedEvents.add(newEvent);
                _receivedEventConnections.add(
                  _ReceivedEvent(
                    eventId: newEvent.id,
                    connectionPubkeys: authenticatedPubkeys,
                  ),
                );
                if (rejectFirstEventPublishes > 0) {
                  rejectFirstEventPublishes--;
                  _send(
                    webSocket,
                    jsonEncode(["OK", newEvent.id, false, rejectEventMessage]),
                  );
                  return;
                }
                bool shouldBroadcastToSubscriptions = true;

                // Check auth for events if required (any authenticated user is OK)
                if (requireAuthForEvents && authenticatedPubkeys.isEmpty) {
                  _send(
                    webSocket,
                    jsonEncode([
                      "OK",
                      newEvent.id,
                      false,
                      "auth-required: we only accept events from authenticated users",
                    ]),
                  );
                  return;
                }
                if (newEvent.kind == ContactList.kKind) {
                  final existing = _contactLists[newEvent.pubKey];
                  if (existing == null || _shouldReplace(existing, newEvent)) {
                    _contactLists[newEvent.pubKey] = newEvent;
                  } else {
                    shouldBroadcastToSubscriptions = false;
                  }
                } else if (newEvent.kind == Metadata.kKind) {
                  final existing = _metadatas[newEvent.pubKey];
                  if (existing == null || _shouldReplace(existing, newEvent)) {
                    _metadatas[newEvent.pubKey] = newEvent;
                  } else {
                    shouldBroadcastToSubscriptions = false;
                  }
                } else if (newEvent.kind == Deletion.kKind) {
                  _storedEvents.add(newEvent);
                  final eventIdsToDelete = newEvent.getTags("e");
                  for (final idToDelete in eventIdsToDelete) {
                    _storedEvents.removeWhere((e) => idToDelete == e.id);
                    // remove from textNotes map
                    if (textNotes != null) {
                      textNotes.removeWhere(
                        (key, event) => event.id == idToDelete,
                      );
                    }
                    //remove from contact lists and metadata
                    _contactLists.removeWhere(
                      (key, event) => event.id == idToDelete,
                    );
                    _metadatas.removeWhere(
                      (key, event) => event.id == idToDelete,
                    );
                  }
                } else if (_isEphemeralKind(newEvent.kind)) {
                  // Ephemeral events (kinds 20000-29999) are broadcast but NOT stored
                  // Also handle NIP-46 if targeting our mock signer
                  if (newEvent.kind == kNip46Kind) {
                    _handleNip46Request(newEvent, webSocket);
                  }
                } else if (_isReplaceableKind(newEvent.kind)) {
                  // NIP-01 replaceable: only one event per (pubkey, kind)
                  final existing = _storedEvents.where(
                    (e) =>
                        e.pubKey == newEvent.pubKey && e.kind == newEvent.kind,
                  );
                  if (existing.isEmpty) {
                    _storedEvents.add(newEvent);
                  } else {
                    final current = existing.first;
                    if (_shouldReplace(current, newEvent)) {
                      _storedEvents.remove(current);
                      _storedEvents.add(newEvent);
                    } else {
                      shouldBroadcastToSubscriptions = false;
                    }
                  }
                } else if (_isAddressableKind(newEvent.kind)) {
                  // NIP-01 addressable: only one event per (pubkey, kind, d-tag)
                  final dTag = newEvent.getDtag() ?? '';
                  final existing = _storedEvents.where(
                    (e) =>
                        e.pubKey == newEvent.pubKey &&
                        e.kind == newEvent.kind &&
                        (e.getDtag() ?? '') == dTag,
                  );
                  if (existing.isEmpty) {
                    _storedEvents.add(newEvent);
                  } else {
                    final current = existing.first;
                    if (_shouldReplace(current, newEvent)) {
                      _storedEvents.remove(current);
                      _storedEvents.add(newEvent);
                    } else {
                      shouldBroadcastToSubscriptions = false;
                    }
                  }
                } else {
                  _storedEvents.add(newEvent);
                }
                if (shouldBroadcastToSubscriptions) {
                  _broadcastEventToSubscriptions(newEvent);
                }
                _send(webSocket, jsonEncode(["OK", newEvent.id, true, ""]));
              } else {
                _send(
                  webSocket,
                  jsonEncode(["OK", newEvent.id, false, "invalid signature"]),
                );
              }
              return;
            }

            if (eventJson[0] == "REQ") {
              String requestId = eventJson[1];
              List<Filter> filters = [];
              if (eventJson.length > 2) {
                for (int i = 2; i < eventJson.length; i++) {
                  if (eventJson[i] is Map<String, dynamic>) {
                    try {
                      filters.add(Filter.fromMap(eventJson[i]));
                    } catch (e) {
                      log(
                        "MockRelay: Error parsing filter item in REQ: ${eventJson[i]}, error: $e",
                      );
                    }
                  } else {
                    log(
                      "MockRelay: Malformed filter item in REQ (not a Map): ${eventJson[i]}",
                    );
                  }
                }
              }

              // recorded before the auth check, so a REQ that gets refused is
              // still visible to tests
              _requestedSubscriptions
                  .putIfAbsent(webSocket, () => {})
                  .add(requestId);
              requestedFilters.add(filters);

              final closeMessage = closeRequestsMessage;
              if (closeMessage != null) {
                _send(
                  webSocket,
                  jsonEncode(["CLOSED", requestId, closeMessage]),
                );
                return;
              }

              if (silenceRequests) {
                return;
              }

              // Check auth: any authenticated user can access all data
              if (requireAuthForRequests && authenticatedPubkeys.isEmpty) {
                _send(
                  webSocket,
                  jsonEncode([
                    "CLOSED",
                    requestId,
                    "auth-required: we can't serve requests to unauthenticated users",
                  ]),
                );
                return;
              }

              if (ignoreRequests) {
                log("MockRelay: ignoring REQ $requestId");
                return;
              }

              if (filters.isNotEmpty) {
                // Store the subscription for this client
                _clientSubscriptions[webSocket]?[requestId] = filters;
                _respondToRequest(webSocket, filters, requestId);
              } else {
                // If no valid filters are provided, send EOSE immediately for this request ID
                log(
                  "MockRelay: No valid filters provided for REQ $requestId, sending EOSE.",
                );
                _send(webSocket, jsonEncode(["EOSE", requestId]));
              }
              return;
            }

            if (eventJson[0] == "CLOSE") {
              String subscriptionId = eventJson[1];
              // Remove the subscription for this client
              if (_clientSubscriptions[webSocket]?.containsKey(
                    subscriptionId,
                  ) ??
                  false) {
                _clientSubscriptions[webSocket]?.remove(subscriptionId);
                log("MockRelay: Closed subscription $subscriptionId");
              } else {
                log(
                  "MockRelay: Attempted to close non-existent subscription $subscriptionId",
                );
              }
              return;
            }

            if (eventJson[0] == "NEG-OPEN") {
              final String subscriptionId = eventJson[1];
              final String payload = eventJson[3];

              // recorded before the auth check, so a refused NEG-OPEN is still
              // visible to tests. It holds the connection's own pubkey set, so
              // it still tells which identity carried the negotiation once the
              // socket is gone and an AUTH that lands later still counts
              _negOpens.add(
                _ReceivedNegOpen(
                  subscriptionId: subscriptionId,
                  connectionPubkeys: authenticatedPubkeys,
                ),
              );

              if (requireAuthForNegentropy && authenticatedPubkeys.isEmpty) {
                const reason =
                    "auth-required: we can't reconcile with unauthenticated users";
                _send(
                  webSocket,
                  jsonEncode(
                    refuseNegentropyWithClosed
                        ? ["CLOSED", subscriptionId, reason]
                        : ["NEG-ERR", subscriptionId, reason],
                  ),
                );
                return;
              }

              _respondToNegentropy(webSocket, subscriptionId, payload);
              return;
            }

            if (eventJson[0] == "NEG-MSG") {
              _respondToNegentropy(webSocket, eventJson[1], eventJson[2]);
              return;
            }

            if (eventJson[0] == "NEG-CLOSE") {
              return;
            }
          },
          onDone: () {
            // Clean up when client disconnects
            _clientSubscriptions.remove(webSocket);
            _authenticatedPubkeys.remove(webSocket);
            _requestedSubscriptions.remove(webSocket);
            log("MockRelay: Client disconnected");
          },
        );
      },
      onError: (error) {
        log('Error: $error');
      },
    );

    log('Listening on localhost:${server.port}');
    myPromise.complete();

    return myPromise.future;
  }

  /// Handlers can still be running after the connection was dropped, and
  /// writing to a closed socket throws. readyState is not a usable guard: it
  /// still reads as open right after close().
  void _send(WebSocket socket, Object message) {
    try {
      socket.add(message);
    } on StateError {
      log('MockRelay: dropped a message for a closed socket');
    }
  }

  /// Answers one negentropy round against [negentropyItems]. A response that is
  /// only the version byte means the relay has nothing left to say, so it is
  /// not sent back and the client ends the session.
  void _respondToNegentropy(
    WebSocket webSocket,
    String subscriptionId,
    String payload,
  ) {
    final limit = silenceNegentropyAfter;
    if (limit != null && negentropyAnswers >= limit) {
      return;
    }

    final items = negentropyItems.entries
        .map((e) => NegentropyItem.fromHex(timestamp: e.value, idHex: e.key))
        .toList();

    try {
      final response = NegentropyEncoder.respond(
        NegentropyEncoder.hexToBytes(payload),
        items,
      );
      if (response.length <= 1) {
        return;
      }
      negentropyAnswers++;
      _send(
        webSocket,
        jsonEncode([
          "NEG-MSG",
          subscriptionId,
          NegentropyEncoder.bytesToHex(response),
        ]),
      );
    } catch (e) {
      _send(webSocket, jsonEncode(["NEG-ERR", subscriptionId, "$e"]));
    }
  }

  void _respondToRequest(
    WebSocket webSocket,
    List<Filter> filters,
    String requestId,
  ) {
    if (sendMalformedEvents) {
      final malformedEventJson =
          '["EVENT", "$requestId", {"id":null,"pubkey":null,"created_at":${DateTime.now().millisecondsSinceEpoch ~/ 1000},"kind":0,"tags":[],"content":null,"sig":null}]';
      _send(webSocket, malformedEventJson);
      _send(webSocket, jsonEncode(["EOSE", requestId]));
      return;
    }

    Set<Nip01Event> allMatchingEvents = {};

    for (Filter filter in filters) {
      List<Nip01Event> eventsForThisFilter = [];

      // Match against contact lists
      if (filter.kinds != null &&
          filter.kinds!.contains(ContactList.kKind) &&
          filter.authors != null &&
          filter.authors!.isNotEmpty) {
        eventsForThisFilter.addAll(
          _contactLists.values
              .where(
                (e) =>
                    filter.authors!.contains(e.pubKey) &&
                    _matchesTimeFilter(e, filter),
              )
              .toList(),
        );
      }
      // Match against metadatas
      else if (filter.kinds != null &&
          filter.kinds!.contains(Metadata.kKind) &&
          filter.authors != null &&
          filter.authors!.isNotEmpty) {
        eventsForThisFilter.addAll(
          _metadatas.values
              .where(
                (e) =>
                    filter.authors!.contains(e.pubKey) &&
                    _matchesTimeFilter(e, filter),
              )
              .toList(),
        );
      }
      // Match against NIP-85 assertions (kinds 30382-30385)
      else if (filter.kinds != null &&
          filter.kinds!.any((k) => k >= 30382 && k <= 30385) &&
          filter.authors != null &&
          filter.authors!.isNotEmpty) {
        eventsForThisFilter.addAll(
          _nip85Assertions.values.where((e) {
            bool kindMatches = filter.kinds!.contains(e.kind);
            bool authorMatches = filter.authors!.contains(e.pubKey);
            bool dTagMatches =
                filter.dTags == null ||
                filter.dTags!.isEmpty ||
                filter.dTags!.contains(e.getDtag());
            return kindMatches && authorMatches && dTagMatches;
          }).toList(),
        );
      }
      // General event matching (storedEvents and textNotes)
      else {
        eventsForThisFilter.addAll(
          _storedEvents.where((event) {
            bool kindMatches =
                filter.kinds == null || filter.kinds!.contains(event.kind);
            bool authorMatches =
                filter.authors == null ||
                filter.authors!.contains(event.pubKey);
            bool idsMatches =
                filter.ids == null || filter.ids!.contains(event.id);
            bool timeMatches = _matchesTimeFilter(event, filter);
            return kindMatches && authorMatches && idsMatches && timeMatches;
          }).toList(),
        );

        if (textNotes != null) {
          eventsForThisFilter.addAll(
            textNotes!.values.where((event) {
              bool kindMatches =
                  filter.kinds == null || filter.kinds!.contains(event.kind);
              bool authorMatches =
                  filter.authors == null ||
                  filter.authors!.contains(event.pubKey);
              bool idsMatches =
                  filter.ids == null || filter.ids!.contains(event.id);
              bool timeMatches = _matchesTimeFilter(event, filter);
              return kindMatches && authorMatches && idsMatches && timeMatches;
            }).toList(),
          );
        }
      }

      // Match against NIP-65s
      if (_nip65s != null) {
        for (var entry in _nip65s!.entries) {
          if (filter.authors != null &&
              filter.authors!.contains(entry.key.publicKey) &&
              (filter.kinds == null || filter.kinds!.contains(Nip65.kKind))) {
            Nip01Event eventToAdd = entry.value
                .toEvent(); // Creates a new event instance
            if (!_matchesTimeFilter(eventToAdd, filter)) continue;
            final Nip01Event? eventToAddSigned;
            if (signEvents && entry.key.privateKey != null) {
              // Sign the new instance, not the one in _nip65s

              eventToAddSigned = Nip01Utils.signWithPrivateKey(
                event: eventToAdd,
                privateKey: entry.key.privateKey!,
              );
            } else {
              eventToAddSigned = null;
            }

            eventsForThisFilter.add(eventToAddSigned ?? eventToAdd);
          }
        }
      }

      // Match against textNotes (again, for specific kinds if not covered by general else)
      // This block might be redundant if general matching for textNotes is sufficient
      // or could be more specific if textNotes have unique matching criteria.
      // For now, ensuring signing is handled correctly if events are matched here.
      if (textNotes != null) {
        for (final entry in textNotes!.entries) {
          bool authorsMatch =
              filter.authors != null &&
              filter.authors!.contains(entry.key.publicKey);
          bool kindsMatch =
              filter.kinds == null ||
              filter.kinds!.contains(entry.value.kind) ||
              (entry.value.kind == Nip01Event.kTextNodeKind &&
                  filter.kinds!.contains(Nip01Event.kTextNodeKind)) ||
              (filter.kinds!.any(
                (k) =>
                    Nip51List.kPossibleKinds.contains(k) &&
                    Nip51List.kPossibleKinds.contains(entry.value.kind),
              ));
          bool timeMatches = _matchesTimeFilter(entry.value, filter);

          if (authorsMatch && kindsMatch && timeMatches) {
            // Clone the event from the map before signing to avoid mutating the stored original
            Nip01Event eventToAdd = entry.value.copyWith();
            Nip01Event? eventToAddSigned;
            if (signEvents && entry.key.privateKey != null) {
              eventToAddSigned = Nip01Utils.signWithPrivateKey(
                event: eventToAdd,
                privateKey: entry.key.privateKey!,
              );
            } else {
              eventToAddSigned = null;
            }
            eventsForThisFilter.add(eventToAddSigned ?? eventToAdd);
          }
        }
      }

      eventsForThisFilter = eventsForThisFilter
          .where((event) => _matchesTagFilters(event, filter))
          .toList();

      // Apply limit per filter - sort by created_at desc and take limit
      if (filter.limit != null && eventsForThisFilter.length > filter.limit!) {
        eventsForThisFilter.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        eventsForThisFilter = eventsForThisFilter.take(filter.limit!).toList();
      }

      allMatchingEvents.addAll(eventsForThisFilter);
    }

    // Apply global relay limit if configured
    List<Nip01Event> eventsToSend = allMatchingEvents.toList();
    if (maxEventsPerRequest != null &&
        eventsToSend.length > maxEventsPerRequest!) {
      eventsToSend.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      eventsToSend = eventsToSend.take(maxEventsPerRequest!).toList();
    }

    for (final event in eventsToSend) {
      _send(
        webSocket,
        jsonEncode([
          "EVENT",
          requestId,
          Nip01EventModel.fromEntity(event).toJson(),
        ]),
      );
    }

    _send(webSocket, jsonEncode(["EOSE", requestId]));
  }

  /// Check if event matches since/until time filters
  bool _matchesTimeFilter(Nip01Event event, Filter filter) {
    if (filter.since != null && event.createdAt < filter.since!) {
      return false;
    }
    if (filter.until != null && event.createdAt > filter.until!) {
      return false;
    }
    return true;
  }

  /// Sends event to all connected clients
  /// If key pair is provided, it will sign the event
  void sendEvent({
    required Nip01Event event,
    required String subId,
    KeyPair? keyPair,
  }) {
    if (_clientSubscriptions.isEmpty) {
      throw Exception("No clients connected");
    }

    Nip01Event? signedEvent;
    if (keyPair != null) {
      signedEvent = Nip01Utils.signWithPrivateKey(
        event: event,
        privateKey: keyPair.privateKey!,
      );
    }

    final eventToSend = signedEvent ?? event;
    final eventToSendModel = Nip01EventModel.fromEntity(eventToSend);

    // Send to all connected clients
    for (var clientSocket in _clientSubscriptions.keys) {
      _send(
        clientSocket,
        jsonEncode(["EVENT", subId, eventToSendModel.toJson()]),
      );
    }
  }

  /// Sends a CLOSED message to all connected clients
  void sendClosed(String subId, {String message = ""}) {
    // Send to all connected clients
    for (var clientSocket in _clientSubscriptions.keys) {
      _send(clientSocket, jsonEncode(["CLOSED", subId, message]));
    }
  }

  /// Check if a kind is ephemeral (20000-29999) per NIP-01
  bool _isEphemeralKind(int kind) {
    return kind >= 20000 && kind < 30000;
  }

  /// Check if a kind is replaceable (10000-19999) per NIP-01.
  /// Kinds 0 and 3 are also replaceable but handled via dedicated maps.
  bool _isReplaceableKind(int kind) {
    return kind >= 10000 && kind < 20000;
  }

  /// Check if a kind is addressable (30000-39999) per NIP-01
  bool _isAddressableKind(int kind) {
    return kind >= 30000 && kind < 40000;
  }

  /// NIP-01 replacement rule: newer created_at wins; on tie, lower id wins.
  bool _shouldReplace(Nip01Event existing, Nip01Event incoming) {
    if (incoming.createdAt > existing.createdAt) return true;
    if (incoming.createdAt < existing.createdAt) return false;
    return incoming.id.compareTo(existing.id) < 0;
  }

  /// Broadcast an event to all clients with matching subscriptions
  void _broadcastEventToSubscriptions(Nip01Event event) {
    for (var clientEntry in _clientSubscriptions.entries) {
      final clientSocket = clientEntry.key;
      final subscriptions = clientEntry.value;

      for (var subEntry in subscriptions.entries) {
        final subscriptionId = subEntry.key;
        final filters = subEntry.value;

        for (var filter in filters) {
          if (_eventMatchesFilter(event, filter)) {
            _send(
              clientSocket,
              jsonEncode([
                "EVENT",
                subscriptionId,
                Nip01EventModel.fromEntity(event).toJson(),
              ]),
            );
            break; // Only send once per subscription
          }
        }
      }
    }
  }

  /// Check if an event matches a filter
  bool _eventMatchesFilter(Nip01Event event, Filter filter) {
    // Check kinds filter
    if (filter.kinds != null && !filter.kinds!.contains(event.kind)) {
      return false;
    }

    // Check authors filter
    if (filter.authors != null && !filter.authors!.contains(event.pubKey)) {
      return false;
    }

    // Check ids filter
    if (filter.ids != null && !filter.ids!.contains(event.id)) {
      return false;
    }

    // Check since filter
    if (filter.since != null && event.createdAt < filter.since!) {
      return false;
    }

    // Check until filter
    if (filter.until != null && event.createdAt > filter.until!) {
      return false;
    }

    return _matchesTagFilters(event, filter);
  }

  bool _matchesTagFilters(Nip01Event event, Filter filter) {
    if (filter.tags == null) return true;

    return filter.tags!.entries.every((filterTag) {
      final tagName = filterTag.key.startsWith('#')
          ? filterTag.key.substring(1)
          : filterTag.key;

      return event.tags.any(
        (eventTag) =>
            eventTag.length > 1 &&
            eventTag[0] == tagName &&
            filterTag.value.contains(eventTag[1]),
      );
    });
  }

  /// Closes all connected client sockets while keeping the server running,
  /// simulating a relay-side disconnect.
  Future<void> closeClientSockets() async {
    // Upgraded sockets are detached from the HttpServer, closing the server
    // leaves them open, so they have to be closed one by one.
    final sockets = _clientSubscriptions.keys.toList();
    for (final socket in sockets) {
      await socket.close();
    }
    _clientSubscriptions.clear();
  }

  Future<void> stopServer() async {
    if (server != null) {
      log('Closing server on localhost:$url');
      // stop accepting before dropping the sockets, otherwise a client that
      // reconnects on its own can come back in between and survive the stop
      await server!.close(force: true);
      server = null;
      await closeClientSockets();
      _authenticatedPubkeys.clear();
      _requestedSubscriptions.clear();
    }
    _releaseReservedPort(_port);
  }

  /// Handle NIP-46 remote signer requests
  void _handleNip46Request(Nip01Event event, WebSocket webSocket) async {
    try {
      // Get the 'p' tag which contains the remote signer's public key
      String? targetPubkey = event.getFirstTag('p');
      if (targetPubkey != remoteSignerPublicKey) {
        // This request is not for our remote signer
        return;
      }

      // Decrypt the content using NIP-44 (as per NIP-46 spec)
      String decryptedContent;
      try {
        decryptedContent = await Nip44.decryptMessage(
          event.content,
          _remoteSignerPrivateKey,
          event.pubKey,
        );
      } catch (e) {
        log('MockRelay: Failed to decrypt NIP-46 request: $e');
        return;
      }

      // Parse the JSON request
      Map<String, dynamic> request = jsonDecode(decryptedContent);
      String? id = request['id'];
      String? method = request['method'];
      List<dynamic>? params = request['params'];

      if (id == null || method == null) {
        log('MockRelay: Invalid NIP-46 request format');
        return;
      }

      // Process the request and generate response
      Map<String, dynamic> response = await _processNip46Method(method, params);
      response['id'] = id;

      // Create response event
      String responseContent = jsonEncode(response);
      String encryptedResponse;
      try {
        encryptedResponse = await Nip44.encryptMessage(
          responseContent,
          _remoteSignerPrivateKey,
          event.pubKey,
        );
      } catch (e) {
        log('MockRelay: Failed to encrypt NIP-46 response: $e');
        return;
      }

      // Create NIP-46 response event
      Nip01Event responseEventUnsinged = Nip01Event(
        pubKey: remoteSignerPublicKey,
        kind: kNip46Kind,
        tags: [
          ['p', event.pubKey], // Tag the requester
        ],
        content: encryptedResponse,
        createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      );
      Nip01Event responseEvent = Nip01Utils.signWithPrivateKey(
        event: responseEventUnsinged,
        privateKey: _remoteSignerPrivateKey,
      );

      // NIP-46 events are ephemeral (kind 24133), broadcast to matching subscriptions
      _broadcastEventToSubscriptions(responseEvent);
    } catch (e) {
      log('MockRelay: Error handling NIP-46 request: $e');
    }
  }

  /// Process NIP-46 methods
  Future<Map<String, dynamic>> _processNip46Method(
    String method,
    List<dynamic>? params,
  ) async {
    try {
      switch (method) {
        case 'connect':
          lastConnectParams = params;
          // Handle connection request with optional secret
          if (params != null && params.isNotEmpty) {
            // In a real implementation, you'd validate the secret here
            String? secret = params[0];
            log('MockRelay: NIP-46 connect with secret: ${secret != null}');
          }
          return {'result': 'ack'};

        case 'ping':
          return {'result': 'pong'};

        case 'switch_relays':
          final relays = switchRelaysResult;
          return {'result': relays == null ? null : jsonEncode(relays)};

        case 'get_relays':
          // Return the relay URL where this signer is available
          return {
            'result': {
              url: {'read': true, 'write': true},
            },
          };

        case 'disconnect':
          // Handle disconnection
          return {'result': 'ack'};

        case 'get_public_key':
          return {'result': remoteSignerPublicKey};

        case 'sign_event':
          if (params == null || params.isEmpty) {
            return {'error': 'Missing event parameter'};
          }

          // NIP-46 sends the event as a JSON string in params[0]
          Map<String, dynamic> eventData;
          if (params[0] is String) {
            eventData = jsonDecode(params[0]);
          } else {
            eventData = params[0];
          }

          // Use the Nip01Event constructor directly
          final Nip01Event eventToSign = Nip01Event(
            pubKey: remoteSignerPublicKey,
            kind: eventData["kind"] ?? 1,
            tags: (eventData["tags"] as List<dynamic>? ?? [])
                .map((tag) => List<String>.from(tag))
                .toList(),
            content: signEventContentOverride ?? eventData["content"] ?? "",
            createdAt:
                (eventData["created_at"] ?? eventData["createdAt"] ?? 0) +
                signEventCreatedAtOffsetSeconds,
          );

          final Nip01Event signedEvent = Nip01Utils.signWithPrivateKey(
            event: eventToSign,
            privateKey: _remoteSignerPrivateKey,
          );

          return {
            'result': Nip01EventModel.fromEntity(signedEvent).toJsonString(),
          };

        case 'nip04_encrypt':
          if (params == null || params.length < 2) {
            return {'error': 'Missing parameters for nip04_encrypt'};
          }

          String pubkey = params[0];
          String plaintext = params[1];
          String encrypted = Nip04.encrypt(
            _remoteSignerPrivateKey,
            pubkey,
            plaintext,
          );

          return {'result': encrypted};

        case 'nip04_decrypt':
          if (params == null || params.length < 2) {
            return {'error': 'Missing parameters for nip04_decrypt'};
          }

          String pubkey = params[0];
          String ciphertext = params[1];
          String decrypted = Nip04.decrypt(
            _remoteSignerPrivateKey,
            pubkey,
            ciphertext,
          );

          return {'result': decrypted};

        case 'nip44_encrypt':
          if (params == null || params.length < 2) {
            return {'error': 'Missing parameters for nip44_encrypt'};
          }

          String pubkey = params[0];
          String plaintext = params[1];
          String encrypted = await Nip44.encryptMessage(
            plaintext,
            _remoteSignerPrivateKey,
            pubkey,
          );

          return {'result': encrypted};

        case 'nip44_decrypt':
          if (params == null || params.length < 2) {
            return {'error': 'Missing parameters for nip44_decrypt'};
          }

          String pubkey = params[0];
          String ciphertext = params[1];
          String decrypted = await Nip44.decryptMessage(
            ciphertext,
            _remoteSignerPrivateKey,
            pubkey,
          );

          return {'result': decrypted};

        default:
          return {'error': 'Unknown method: $method'};
      }
    } catch (e) {
      return {'error': 'Error processing method $method: $e'};
    }
  }

  static String? _requestIdOf(dynamic message) {
    if (message is! String || !message.startsWith('["REQ"')) return null;
    try {
      final decoded = json.decode(message);
      return decoded is List && decoded.length > 1 && decoded[1] is String
          ? decoded[1] as String
          : null;
    } catch (_) {
      return null;
    }
  }
}

/// One NEG-OPEN as the relay received it.
///
/// [connectionPubkeys] is the connection's own set, not a copy, so a NEG-OPEN
/// sent before the AUTH that follows it still counts as carried by the
/// identity that connection ended up holding.
class _ReceivedNegOpen {
  final String subscriptionId;
  final Set<String> connectionPubkeys;

  _ReceivedNegOpen({
    required this.subscriptionId,
    required this.connectionPubkeys,
  });
}

class _ReceivedEvent {
  final String eventId;

  /// the connection's own set, mutated in place when its AUTH is accepted
  final Set<String> connectionPubkeys;

  _ReceivedEvent({required this.eventId, required this.connectionPubkeys});
}
