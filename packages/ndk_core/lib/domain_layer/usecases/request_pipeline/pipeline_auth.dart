import 'dart:async';

import '../../../config/request_defaults.dart';
import '../../../shared/decode_nostr_msg/decode_nostr_msg.dart';
import '../../../shared/logger/logger.dart';
import '../../entities/account.dart';
import '../../entities/auth_accounts.dart';
import '../../entities/auth_handler.dart';
import '../../entities/auth_policy.dart';
import '../../entities/connection_source.dart';
import '../../entities/nip_01_event.dart';
import '../../entities/nostr_message_raw.dart';
import '../../entities/relay_connection_key.dart';
import '../../entities/request_pipeline/request_pipeline_entities.dart';
import '../../repositories/request_pipeline/pipeline_frame_sink.dart';
import '../nip42/auth_event.dart';

typedef PipelineOpenConnection = Future<bool> Function(
  RelayConnectionKey key, {
  ConnectionSource source,
});

typedef PipelineSendAuthEvent = Future<void> Function(
  RelayConnectionKey key,
  Nip01Event event,
);

typedef PipelineConnectionGeneration = int Function(RelayConnectionKey key);

class _PendingAuth {
  final RelayConnectionKey key;
  final Completer<bool> completer;
  final Timer timer;

  _PendingAuth({
    required this.key,
    required this.completer,
    required this.timer,
  });
}

/// Standalone NIP-42 component for the request pipeline.
///
/// It owns challenges, consent, pending AUTH OKs and authenticated connection
/// state. It communicates with the request coordinator through explicit
/// methods/events and with the transport only through the injected callbacks;
/// it never calls `RelayManager` or reads its state.
class PipelineAuth implements PipelineFrameSink {
  final AuthAccounts? accounts;
  final AuthHandler? authHandler;
  final Duration authCallbackTimeout;
  final Duration authChallengeTimeout;
  final PipelineOpenConnection openConnection;
  final PipelineSendAuthEvent sendAuthEvent;
  final PipelineConnectionGeneration generationOf;

  final Map<RelayConnectionKey, String> _challenges = {};
  final Map<RelayConnectionKey, Completer<String>> _challengeWaiters = {};
  final Map<RelayConnectionKey, Future<bool>> _authenticating = {};
  final Map<RelayConnectionKey, List<TimeoutPausable>> _pausedWhileSigning = {};
  final Set<RelayConnectionKey> _signing = {};
  final Map<RelayConnectionKey, Future<bool>> _consents = {};
  final Set<RelayConnectionKey> _authenticated = {};
  final Map<RelayConnectionKey, Account> _boundAccounts = {};
  final Map<({RelayConnectionKey key, String eventId}), _PendingAuth>
  _pendingAuths = {};

  final StreamController<PipelineAuthEvent> _events =
      StreamController<PipelineAuthEvent>.broadcast();

  PipelineAuth({
    this.accounts,
    this.authHandler,
    this.authCallbackTimeout = RequestDefaults.DEFAULT_AUTH_CALLBACK_TIMEOUT,
    this.authChallengeTimeout = RequestDefaults.DEFAULT_AUTH_CHALLENGE_TIMEOUT,
    required this.openConnection,
    required this.sendAuthEvent,
    required this.generationOf,
  });

  /// Coordinator-facing view of auth activity.
  Stream<PipelineAuthEvent> get events => _events.stream;

  /// Account a request may reveal, according to its policy.
  Account? accountForAuth(AuthPolicy? auth) {
    switch (auth) {
      case AuthPolicyNever():
        return null;
      case AuthPolicyAllow(:final account):
      case AuthPolicyRequire(:final account):
        return account.signer.canSign() ? account : null;
      case null:
        // Legacy behavior: with no explicit policy, only a configured consent
        // handler may reveal the logged account.
        if (authHandler == null) return null;
        final logged = accounts?.getLoggedAccount();
        return logged != null && logged.signer.canSign() ? logged : null;
    }
  }

  /// Connection a request should start on. Required auth starts bound;
  /// everything else starts anonymous and may be upgraded after a refusal.
  /// The timeout of [pausing] stands still while the [AuthHandler] decides.
  Future<RelayConnectionKey?> initialKeyFor(
    String url,
    AuthPolicy? auth, {
    ConnectionSource source = ConnectionSource.explicit,
    TimeoutPausable? pausing,
  }) async {
    if (auth is AuthPolicyRequire) {
      final account = accountForAuth(auth);
      if (account == null) return null;
      return openBound(url, account, source: source, pausing: pausing);
    }
    return RelayConnectionKey.anonymous(url);
  }

  /// Opens or reuses a connection bound to [account]. Binding is not AUTH: the
  /// relay may serve requests without ever challenging the connection.
  /// The timeout of [pausing] stands still while the [AuthHandler] decides.
  Future<RelayConnectionKey?> openBound(
    String url,
    Account account, {
    ConnectionSource source = ConnectionSource.explicit,
    TimeoutPausable? pausing,
  }) async {
    final key = await bind(url, account, pausing: pausing);
    if (key == null) return null;

    final opened = await openConnection(key, source: source);
    return opened ? key : null;
  }

  /// Reserves the connection to [url] for [account] without opening it.
  ///
  /// Null when [account] cannot sign or the [AuthHandler] declines. The timeout
  /// of [pausing] stands still while the handler decides.
  Future<RelayConnectionKey?> bind(
    String url,
    Account account, {
    TimeoutPausable? pausing,
  }) async {
    if (!account.signer.canSign()) return null;

    final key = RelayConnectionKey.authenticated(url, account.pubkey);
    if (_boundAccounts.containsKey(key)) return key;

    pausing?.pauseTimeout();
    try {
      if (!await _consent(key)) return null;
    } finally {
      pausing?.resumeTimeout();
    }
    _boundAccounts[key] = account;
    return key;
  }

  Future<bool> _consent(RelayConnectionKey key) async {
    final handler = authHandler;
    if (handler == null) return true;

    final pending = _consents[key];
    if (pending != null) return await pending;

    final completer = Completer<bool>();
    final future = completer.future;
    _consents[key] = future;
    try {
      final allowed = await handler(key.url, key.pubkey!);
      completer.complete(allowed);
      return allowed;
    } catch (e) {
      Logger.log.w(() => 'auth handler failed for ${key.canonical}: $e');
      completer.complete(false);
      return false;
    } finally {
      if (identical(_consents[key], future)) _consents.remove(key);
    }
  }

  @override
  bool isAuthenticated(RelayConnectionKey key) =>
      _authenticated.contains(key) &&
      isCurrentGeneration(key, generationOf(key));

  bool hasChallenge(RelayConnectionKey key) => _challenges.containsKey(key);

  bool isCurrentGeneration(RelayConnectionKey key, int generation) =>
      generationOf(key) == generation;

  /// Pool hook: consumes AUTH challenges and AUTH OKs before REQ routing.
  @override
  bool handleFrame(RelayConnectionKey key, String raw) {
    final msg = decodeNostrMsg(raw);
    if (msg.type == NostrMessageRawType.auth) {
      final data = msg.otherData;
      if (data is List && data.length > 1 && data[1] is String) {
        final challenge = data[1] as String;
        _challenges[key] = challenge;
        final waiter = _challengeWaiters.remove(key);
        waiter?.complete(challenge);
        if (!key.isAnonymous && _accountForConnection(key) != null) {
          unawaited(authenticateConnection(key));
        }
      }
      return true;
    }

    if (msg.type == NostrMessageRawType.ok) {
      final data = msg.otherData;
      if (data is List && data.length > 2 && data[1] is String) {
        final pendingKey = (key: key, eventId: data[1] as String);
        if (_pendingAuths.containsKey(pendingKey)) {
          final message = data.length > 3 ? data[3] : null;
          _resolvePendingAuth(
            pendingKey,
            data[2] == true,
            message is String ? message : null,
          );
          return true;
        }
      }
    }
    return false;
  }

  /// Invalidates all auth state tied to the socket that just died/replaced.
  @override
  void onTransportChanged(RelayConnectionKey key) {
    _challenges.remove(key);
    final waiter = _challengeWaiters.remove(key);
    waiter?.completeError(StateError('transport changed'));

    final pending = _pendingAuths.entries
        .where((entry) => entry.value.key == key)
        .toList();
    for (final entry in pending) {
      _resolvePendingAuth(entry.key, false, 'transport changed');
    }
    _authenticated.remove(key);
    _authenticating.remove(key);
    if (!_events.isClosed) {
      _events.add(PipelineAuthTransportChanged(key));
    }
  }

  /// Full NIP-42 handshake. Concurrent callers share one AUTH.
  ///
  /// The timeout of [pausing] stands still while the signer signs the AUTH
  /// event, not while the relay is waited for.
  Future<bool> authenticateConnection(
    RelayConnectionKey key, {
    TimeoutPausable? pausing,
  }) async {
    final future = _authenticating[key] ?? _startAuthenticating(key);
    if (pausing == null) return await future;

    _pausedWhileSigning.putIfAbsent(key, () => []).add(pausing);
    if (_signing.contains(key)) pausing.pauseTimeout();
    try {
      return await future;
    } finally {
      final waiting = _pausedWhileSigning[key];
      if ((waiting?.remove(pausing) ?? false) && _signing.contains(key)) {
        pausing.resumeTimeout();
      }
      if (waiting?.isEmpty ?? false) _pausedWhileSigning.remove(key);
    }
  }

  Future<bool> _startAuthenticating(RelayConnectionKey key) {
    final future = _authenticate(key);
    _authenticating[key] = future;
    future.whenComplete(() {
      if (identical(_authenticating[key], future)) {
        _authenticating.remove(key);
      }
    }).ignore();
    return future;
  }

  Future<Nip01Event> _sign(
    Account account,
    RelayConnectionKey key,
    Nip01Event event,
  ) async {
    _signing.add(key);
    for (final pausing in [...?_pausedWhileSigning[key]]) {
      pausing.pauseTimeout();
    }
    try {
      return await account.signer.sign(event);
    } finally {
      _signing.remove(key);
      for (final pausing in [...?_pausedWhileSigning[key]]) {
        pausing.resumeTimeout();
      }
    }
  }

  Future<bool> _authenticate(RelayConnectionKey key) async {
    if (key.isAnonymous || isAuthenticated(key)) return key.pubkey != null;

    final generation = generationOf(key);
    final account = _accountForConnection(key);
    if (account == null || !account.signer.canSign()) return false;

    final challenge = await _awaitChallenge(key);
    if (challenge == null || !isCurrentGeneration(key, generation)) {
      return false;
    }

    final authEvent = AuthEvent(
      pubKey: account.pubkey,
      tags: [
        ['relay', key.url],
        ['challenge', challenge],
      ],
    );

    late final Nip01Event signed;
    try {
      signed = await _sign(account, key, authEvent);
    } catch (e) {
      Logger.log.w(() => 'could not sign AUTH for ${key.canonical}: $e');
      _fail(key, '$e');
      return false;
    }
    if (!isCurrentGeneration(key, generation)) return false;

    final pendingKey = (key: key, eventId: signed.id);
    final completer = Completer<bool>();
    final timer = Timer(authCallbackTimeout, () {
      _resolvePendingAuth(pendingKey, false, 'AUTH OK timed out');
    });
    _pendingAuths[pendingKey] = _PendingAuth(
      key: key,
      completer: completer,
      timer: timer,
    );

    try {
      await sendAuthEvent(key, signed);
    } catch (e) {
      _resolvePendingAuth(pendingKey, false, '$e');
      return false;
    }

    final accepted = await completer.future;
    if (accepted && isCurrentGeneration(key, generation)) {
      _authenticated.add(key);
      if (!_events.isClosed) {
        _events.add(PipelineAuthAccepted(key, signed.id));
      }
      return true;
    }

    if (!accepted) _fail(key, 'AUTH was rejected');
    return false;
  }

  Future<String?> _awaitChallenge(RelayConnectionKey key) async {
    final stored = _challenges[key];
    if (stored != null) return stored;

    final completer = Completer<String>();
    final future = completer.future;
    _challengeWaiters[key] = completer;
    try {
      return await future.timeout(authChallengeTimeout);
    } on TimeoutException {
      return null;
    } on StateError {
      return null;
    } finally {
      if (identical(_challengeWaiters[key], completer)) {
        _challengeWaiters.remove(key);
      }
    }
  }

  Account? _accountForConnection(RelayConnectionKey key) {
    final pubkey = key.pubkey;
    if (pubkey == null) return null;
    final registered = accounts?.accounts[pubkey.toLowerCase()];
    return registered ?? _boundAccounts[key];
  }

  void _resolvePendingAuth(
    ({RelayConnectionKey key, String eventId}) pendingKey,
    bool accepted,
    String? message,
  ) {
    final pending = _pendingAuths.remove(pendingKey);
    if (pending == null) return;
    pending.timer.cancel();
    if (!pending.completer.isCompleted) {
      pending.completer.complete(accepted);
    }
    if (!accepted && message != null) {
      _fail(pending.key, message);
    }
  }

  void _fail(RelayConnectionKey key, String reason) {
    if (!_events.isClosed) {
      _events.add(PipelineAuthFailed(key, reason));
    }
  }

  Future<void> dispose() async {
    for (final pending in _pendingAuths.values.toList()) {
      pending.timer.cancel();
      if (!pending.completer.isCompleted) pending.completer.complete(false);
    }
    _pendingAuths.clear();
    for (final waiter in _challengeWaiters.values) {
      if (!waiter.isCompleted) {
        waiter.completeError(StateError('auth disposed'));
      }
    }
    _challengeWaiters.clear();
    await _events.close();
  }
}
