import 'dart:async';

import 'package:rxdart/rxdart.dart';

import '../../config/rx_defaults.dart';
import '../../shared/logger/logger.dart';
import 'filter.dart';
import 'ndk_request.dart';
import 'nip_01_event.dart';
import 'auth_handler.dart';
import 'auth_policy.dart';
import 'relay_connection_key.dart';
import 'relay_request_outcome.dart';

/// Single relay request state
class RelayRequestState {
  /// connection this request was sent on
  final RelayConnectionKey key;

  /// url of the relay this request was sent to
  String get url => key.url;

  /// called by the owning [RequestState] whenever a field the outcome is
  /// derived from changes, so the outcome never has to be derived on read
  void Function()? onOutcomeChanged;

  bool _receivedEOSE = false;

  /// did the relay give everything it stored
  bool get receivedEOSE => _receivedEOSE;

  set receivedEOSE(bool value) {
    if (_receivedEOSE == value) return;
    _receivedEOSE = value;
    onOutcomeChanged?.call();
  }

  bool _receivedClosed = false;

  /// did the relay end the request itself
  bool get receivedClosed => _receivedClosed;

  set receivedClosed(bool value) {
    if (_receivedClosed == value) return;
    _receivedClosed = value;
    onOutcomeChanged?.call();
  }

  String? _closedMessage;

  /// message the relay sent with its CLOSED, null when it sent none
  String? get closedMessage => _closedMessage;

  set closedMessage(String? value) {
    if (_closedMessage == value) return;
    _closedMessage = value;
    onOutcomeChanged?.call();
  }

  bool _connectionGone = false;

  /// set when the connection was gone before the relay ended the request
  bool get connectionGone => _connectionGone;

  set connectionGone(bool value) {
    if (_connectionGone == value) return;
    _connectionGone = value;
    onOutcomeChanged?.call();
  }

  bool _notSent = false;

  /// set when the request could not be sent on this connection
  bool get notSent => _notSent;

  String? _notSentReason;

  /// what kept the request from being sent, see [markNotSent]
  String? get notSentReason => _notSentReason;

  bool _retryingAuth = false;

  /// set while this connection authenticates to satisfy the request: the relay
  /// closed it, but it is on its way back and must not count as finished
  bool get retryingAuth => _retryingAuth;

  set retryingAuth(bool value) {
    if (_retryingAuth == value) return;
    _retryingAuth = value;
    onOutcomeChanged?.call();
  }

  List<Filter> filters;

  /// default const
  RelayRequestState(this.key, this.filters);

  /// The relay ended the request with a CLOSED carrying [message].
  ///
  /// Both at once, so the outcome is never observed as a CLOSED stripped of
  /// the reason the relay gave for it.
  void markClosed(String? message) {
    if (_receivedClosed && _closedMessage == message) return;
    _receivedClosed = true;
    _closedMessage = message;
    onOutcomeChanged?.call();
  }

  /// The request could not be sent on this connection, because of [reason].
  void markNotSent(String reason) {
    if (_notSent && _notSentReason == reason) return;
    _notSent = true;
    _notSentReason = reason;
    onOutcomeChanged?.call();
  }

  /// The request is on its way to the relay again, so whatever ended it the
  /// last time no longer holds.
  void markSent() {
    if (!_receivedClosed &&
        _closedMessage == null &&
        !_connectionGone &&
        !_notSent &&
        !_retryingAuth) {
      return;
    }
    _receivedClosed = false;
    _closedMessage = null;
    _connectionGone = false;
    _notSent = false;
    _notSentReason = null;
    _retryingAuth = false;
    onOutcomeChanged?.call();
  }
}

/// State per request for multiple relays
class RequestState implements TimeoutPausable {
  ReplaySubject<Nip01Event> controller = ReplaySubject<Nip01Event>(
    maxSize: RX_REPLAYSUBJECT_MAX_EVENTS,
  );

  /// [networkController] used by engines to write their response
  StreamController<Nip01Event> networkController =
      StreamController<Nip01Event>();

  /// [cacheController] is the controller cacheRead writes to
  StreamController<Nip01Event> cacheController = StreamController<Nip01Event>();

  /// ids that got already returned by this request
  Set<String> returnedIds = {};

  Timer? _timeout;
  DateTime? _timeoutStartedAt;
  Duration? _timeoutLeftAtStart;
  Duration? _remainingTimeout;
  int _timeoutPauses = 0;

  Stream<Nip01Event> get stream => controller.stream;

  /// request id
  String get id => request.id;

  /// is this a subscription?
  bool get isSubscription => !request.closeOnEOSE;

  ///! our requests tracking obj
  // key is the connection the request was sent on, value is RelayRequestState
  Map<RelayConnectionKey, RelayRequestState> requests = {};

  /// send paths still working out which connection to use, before they show up
  /// in [requests]. The relay that answers first must not look like the only
  /// one this request ever had, or the stream closes on the others
  int pendingConnections = 0;

  // the connections of one relay, so collapsing a url into its outcome reads
  // them instead of scanning every connection of the request
  final Map<String, List<RelayRequestState>> _requestsByUrl = {};

  /// the original request
  NdkRequest request;

  /// this is the working filter obj, gets initialized with user provided filters.
  /// Then on each step (cache, network) resolved filters get removed/updated
  final List<Filter> unresolvedFilters;

  /// timeout duration, closes all streams
  Duration? timeoutDuration;

  bool _timedOut = false;

  /// set when the request ended on its timeout instead of on the relays
  bool get timedOut => _timedOut;

  set timedOut(bool value) {
    if (_timedOut == value) return;
    _timedOut = value;
    _refreshRelayOutcomes();
  }

  /// request this one was merged into by the concurrency check, when its stream
  /// got replaced by an identical request already in flight
  RequestState? servedBy;

  /// called when timeout is triggered
  Function(RequestState)? onTimeout;

  late StreamSubscription<Nip01Event> _streamSubscription;

  /// Cancels the timeout timer without closing streams.
  /// Used when a duplicate request is detected and this request's stream
  /// will be fed from another in-flight request.
  void cancelTimeout() {
    _timeout?.cancel();
    _timeout = null;
    _remainingTimeout = null;
  }

  /// Creates a new [RequestState] instance
  RequestState(this.request) : unresolvedFilters = request.filters {
    // if we have a timeout set, we start it
    if (request.timeoutDuration != null) {
      timeoutDuration = request.timeoutDuration;
      _startTimeout(timeoutDuration!);
    }
    _streamSubscription = controller.listen(
      (e) {},
      onDone: () {
        if (_timeout != null) {
          _timeout!.cancel();
        }
        _remainingTimeout = null;
        // a query ends here rather than on close(), its controller is closed
        // by the response cleaner once every relay is done
        _relayOutcomesDone = true;
        _relayOutcomesSubject?.close();
        _streamSubscription.cancel();
      },
    );
  }

  void _startTimeout(Duration duration) {
    _timeoutStartedAt = DateTime.now();
    _timeoutLeftAtStart = duration;
    _timeout = Timer(duration, () {
      timedOut = true;
      onTimeout?.call(this);
      close();
    });
  }

  /// Pauses the timeout timer. Call this before signing starts.
  @override
  void pauseTimeout() {
    _timeoutPauses++;
    if (_timeoutPauses > 1 || _timeout == null || !_timeout!.isActive) return;

    final elapsed = DateTime.now().difference(_timeoutStartedAt!);
    final remaining = _timeoutLeftAtStart! - elapsed;
    _remainingTimeout = remaining.isNegative ? Duration.zero : remaining;
    _timeout!.cancel();
    _timeout = null;
  }

  /// Resumes the timeout timer. Call this after signing completes.
  @override
  void resumeTimeout() {
    if (_timeoutPauses == 0) return;
    _timeoutPauses--;
    final remaining = _remainingTimeout;
    if (_timeoutPauses > 0 || remaining == null) return;
    _remainingTimeout = null;
    _startTimeout(remaining);
  }

  /// checks if all requests finished (received EOSE or CLOSED, or could not be
  /// sent)
  bool get didAllRequestsFinish =>
      pendingConnections == 0 &&
      requests.values.every(
        (element) =>
            (element.receivedEOSE ||
                element.receivedClosed ||
                element.notSent) &&
            !element.retryingAuth,
      );

  final Map<String, RelayRequestOutcome> _relayOutcomes = {};

  Map<String, RelayRequestOutcome>? _relayOutcomesSnapshot;

  BehaviorSubject<Map<String, RelayRequestOutcome>>? _relayOutcomesSubject;

  bool _relayOutcomesDone = false;

  /// [_relayOutcomes] as it is handed out, built on demand: a request whose
  /// outcomes nobody reads or watches copies nothing.
  Map<String, RelayRequestOutcome> get _ownRelayOutcomes =>
      _relayOutcomesSnapshot ??= Map.unmodifiable(_relayOutcomes);

  /// What the request ended with on each relay it was sent to, as it stands now
  ///
  /// Keyed by relay url: several connections to one relay collapse into the
  /// outcome that comes first in [RelayRequestStatus].
  Map<String, RelayRequestOutcome> get relayOutcomes =>
      servedBy?.relayOutcomes ?? _ownRelayOutcomes;

  /// [relayOutcomes] on every change, starting with what it holds right now,
  /// and closed once the request is over.
  ///
  /// Late subscribers get the current outcomes instead of missing everything
  /// the relays answered before they listened.
  Stream<Map<String, RelayRequestOutcome>> get relayOutcomesStream {
    final served = servedBy;
    if (served != null) {
      return served.relayOutcomesStream;
    }
    final subject = _relayOutcomesSubject ??= BehaviorSubject.seeded(
      _ownRelayOutcomes,
    );
    // asked for once the request is over: nothing is left to close a subject
    // created this late, and a closed one still replays what it ended on
    if (_relayOutcomesDone) {
      subject.close();
    }
    return subject.stream;
  }

  /// Recomputes every relay, for a change that reaches all of them at once.
  void _refreshRelayOutcomes() {
    var changed = false;
    for (final url in _requestsByUrl.keys) {
      changed = _recomputeRelayOutcome(url) || changed;
    }
    if (changed) {
      _publishRelayOutcomes();
    }
  }

  void _onRelayRequestChanged(String url) {
    if (_recomputeRelayOutcome(url)) {
      _publishRelayOutcomes();
    }
  }

  /// Collapses the connections to [url] into its outcome, returning whether
  /// that outcome moved.
  bool _recomputeRelayOutcome(String url) {
    RelayRequestOutcome? collapsed;
    for (final request in _requestsByUrl[url] ?? const <RelayRequestState>[]) {
      final outcome = _outcomeOf(request);
      if (collapsed == null || outcome.status.index < collapsed.status.index) {
        collapsed = outcome;
      }
    }
    if (collapsed == null) {
      return _relayOutcomes.remove(url) != null;
    }
    if (_relayOutcomes[url] == collapsed) {
      return false;
    }
    _relayOutcomes[url] = collapsed;
    return true;
  }

  void _publishRelayOutcomes() {
    _relayOutcomesSnapshot = null;
    final subject = _relayOutcomesSubject;
    if (subject != null && !subject.isClosed) {
      subject.add(_ownRelayOutcomes);
    }
  }

  RelayRequestOutcome _outcomeOf(RelayRequestState request) {
    if (request.retryingAuth) {
      return const RelayRequestOutcome(RelayRequestStatus.pending);
    }
    if (request.receivedEOSE) {
      return const RelayRequestOutcome(RelayRequestStatus.eose);
    }
    if (request.receivedClosed) {
      return RelayRequestOutcome(
        RelayRequestStatus.closed,
        message: request.closedMessage,
      );
    }
    if (request.notSent) {
      return RelayRequestOutcome(
        RelayRequestStatus.notSent,
        message: request.notSentReason,
      );
    }
    if (request.connectionGone) {
      return const RelayRequestOutcome(RelayRequestStatus.disconnected);
    }
    if (timedOut) {
      return const RelayRequestOutcome(RelayRequestStatus.timedOut);
    }
    return const RelayRequestOutcome(RelayRequestStatus.pending);
  }

  /// Adds single relay request to the state
  void addRequest(RelayConnectionKey key, List<Filter> filters) {
    if (requests.containsKey(key)) return;
    _trackRequest(RelayRequestState(key, filters));
  }

  /// Adds single relay request to the state, merging [filters] into the one
  /// already tracked on the same connection
  void registerRequest(RelayConnectionKey key, List<Filter> filters) {
    final tracked = requests[key];
    if (tracked != null) {
      tracked.filters.addAll(filters);
      return;
    }
    _trackRequest(RelayRequestState(key, filters));
  }

  /// Drops a relay request, for a relay the request could not be sent to
  void removeRequest(RelayConnectionKey key) {
    final dropped = requests.remove(key);
    if (dropped == null) return;
    dropped.onOutcomeChanged = null;
    final onUrl = _requestsByUrl[dropped.url];
    if (onUrl != null) {
      onUrl.remove(dropped);
      if (onUrl.isEmpty) {
        _requestsByUrl.remove(dropped.url);
      }
    }
    _onRelayRequestChanged(dropped.url);
  }

  void _trackRequest(RelayRequestState request) {
    request.onOutcomeChanged = () => _onRelayRequestChanged(request.url);
    requests[request.key] = request;
    _requestsByUrl.putIfAbsent(request.url, () => []).add(request);
    _onRelayRequestChanged(request.url);
  }

  /// Adds a request towards [url] on the connection this request's [AuthPolicy]
  /// allows. A relay no connection can satisfy is skipped: falling back to the
  /// anonymous one is what the caller ruled out.
  void addRequestForRelay(String url, List<Filter> filters) {
    final key = RelayConnectionKey.forAuth(url, request.auth);
    if (key == null) {
      Logger.log.w(() => "No connection can carry ${request.id} to $url");
      return;
    }
    addRequest(key, filters);
  }

  /// Closes the network stream if the request was not sent to any relay.
  /// Engines call this once they are done dispatching: without a relay to
  /// answer, nothing would end the request but its timeout. A send path that
  /// is still working out its connection still counts, it may yet register one.
  void closeIfNoRelays() {
    if (requests.isNotEmpty ||
        pendingConnections > 0 ||
        networkController.isClosed) {
      return;
    }
    networkController.close();
  }

  final Completer<void> _aborted = Completer<void>();

  /// Completes when the request is ended early by [close], on its timeout or
  /// when the subscription is closed. A request that ends on the relays does
  /// not complete it, so its events are still verified and delivered.
  Future<void> get aborted => _aborted.future;

  /// closes all streams
  Future<void> close() async {
    if (!_aborted.isCompleted) _aborted.complete();
    cancelTimeout();
    await networkController.close();
    await cacheController.close();
    await controller.close();
  }
}
