import 'dart:async';
import 'dart:collection';

import '../../../config/relay_defaults.dart';
import '../../entities/account.dart';
import '../../entities/auth_handler.dart';
import '../../entities/auth_policy.dart';
import '../../entities/broadcast_pipeline/broadcast_pipeline_entities.dart';
import '../../entities/connection_source.dart';
import '../../entities/nip_01_event.dart';
import '../../entities/relay_connection_key.dart';
import '../../entities/relay_publish_outcome.dart';
import '../request_pipeline/pipeline_auth.dart';
import '../request_pipeline/pipeline_connection_pool.dart';

/// Why an event must not be sent after all, null to send it.
typedef BroadcastSkipCheck = Future<String?> Function(Nip01Event event);

/// Reports what became of a target of the plan [planVersion].
typedef BroadcastOutcomeCallback = void Function(
  String planVersion,
  BroadcastTarget target,
  RelayPublishOutcome outcome,
);

/// Sends one broadcast to the targets of its plans.
///
/// It opens the connections, answers `auth-required` within the limits of
/// [BroadcastDescriptor.auth] and sends once more when a connection drops before
/// the relay answered. It does not decide when the broadcast is done.
class BroadcastCoordinator {
  /// connections the event is sent on
  final PipelineRelayPool pool;

  /// NIP-42 state of those connections
  final PipelineAuth auth;

  /// what is sent
  final BroadcastDescriptor broadcast;

  /// how long a relay may take to answer once the event is sent
  final Duration answerTimeout;

  /// how many targets are worked on at the same time
  final int maxConcurrentTargets;

  /// asked before each send, once the connection is open
  final BroadcastSkipCheck? skipCheck;

  /// paused while an [AuthHandler] decides
  final TimeoutPausable? pausing;

  /// called once per target, unless [stop] came first
  final BroadcastOutcomeCallback onOutcome;

  final Queue<(String, BroadcastTarget)> _waiting = Queue();
  int _running = 0;
  bool _stopped = false;

  /// creates a new [BroadcastCoordinator]
  BroadcastCoordinator({
    required this.pool,
    required this.auth,
    required this.broadcast,
    required this.answerTimeout,
    required this.onOutcome,
    this.maxConcurrentTargets = 50,
    this.skipCheck,
    this.pausing,
  });

  /// Sends to [targets], which belong to the plan [planVersion].
  void execute(String planVersion, Iterable<BroadcastTarget> targets) {
    if (_stopped) return;
    _waiting.addAll([for (final target in targets) (planVersion, target)]);
    _startWaiting();
  }

  /// Sends nothing more and reports no further outcome.
  void stop() {
    _stopped = true;
    _waiting.clear();
  }

  void _startWaiting() {
    while (_waiting.isNotEmpty && _running < maxConcurrentTargets) {
      final (planVersion, target) = _waiting.removeFirst();
      _running++;
      unawaited(_run(planVersion, target));
    }
  }

  Future<void> _run(String planVersion, BroadcastTarget target) async {
    RelayPublishOutcome outcome;
    try {
      outcome = await _deliver(target.relayUrl);
    } catch (e) {
      outcome = _notSent('$e');
    }
    _running--;
    if (_stopped) return;
    onOutcome(planVersion, target, outcome);
    _startWaiting();
  }

  Future<RelayPublishOutcome> _deliver(String url) async {
    final policy = broadcast.auth;
    final key = policy is AuthPolicyRequire
        ? await auth.bind(url, policy.account, pausing: pausing)
        : RelayConnectionKey.anonymous(url);
    if (key == null) {
      return _notBound((policy as AuthPolicyRequire).account);
    }

    final first = await _send(key);
    if (_stopped || !_asksForAuth(first)) return first;

    final account = _accountForAuth();
    if (account == null) {
      return _authRefused('this broadcast may not reveal an identity');
    }
    final bound = key.isAnonymous
        ? await auth.bind(url, account, pausing: pausing)
        : key;
    if (bound == null) return _notBound(account);

    final beforeAuth = key.isAnonymous ? await _send(bound) : first;
    if (_stopped || !_asksForAuth(beforeAuth)) return beforeAuth;

    if (!await auth.authenticateConnection(bound)) {
      return _authRefused('authentication failed');
    }
    final afterAuth = await _send(bound);
    return _asksForAuth(afterAuth)
        ? RelayPublishOutcome(
            RelayPublishStatus.authRefused,
            message: afterAuth.message,
          )
        : afterAuth;
  }

  Future<RelayPublishOutcome> _send(
    RelayConnectionKey key, {
    bool resendWhenDropped = true,
  }) async {
    if (_stopped) return _notSent('the broadcast has ended');
    final failure = await pool.tryConnect(
      key,
      connectionSource: ConnectionSource.broadcastSpecific,
      connectTimeout: const Duration(seconds: BROADCAST_CONNECT_TIMEOUT),
      failFast: true,
    );
    if (failure != null) {
      return _notSent('error: could not connect to ${key.url}: $failure');
    }

    final skipReason = await skipCheck?.call(broadcast.event);
    if (skipReason != null) return _notSent(skipReason);
    if (_stopped) return _notSent('the broadcast has ended');

    final outcome = await pool.publish(
      key,
      broadcast.event,
      timeout: answerTimeout,
      connectionSource: ConnectionSource.broadcastSpecific,
    );
    return outcome.status == RelayPublishStatus.disconnected &&
            resendWhenDropped
        ? _send(key, resendWhenDropped: false)
        : outcome;
  }

  Account? _accountForAuth() {
    if (broadcast.auth == null && auth.authHandler != null) {
      final author = auth.accounts?.accounts[broadcast.event.pubKey];
      if (author != null && author.signer.canSign()) return author;
    }
    return auth.accountForAuth(broadcast.auth);
  }

  static bool _asksForAuth(RelayPublishOutcome outcome) =>
      outcome.status == RelayPublishStatus.rejected &&
      (outcome.message?.startsWith('auth-required') ?? false);

  static RelayPublishOutcome _authRefused(String reason) => RelayPublishOutcome(
    RelayPublishStatus.authRefused,
    message: 'auth-required: $reason',
  );

  static RelayPublishOutcome _notBound(Account account) {
    final reason = account.signer.canSign()
        ? 'not allowed to authenticate as ${account.pubkey}'
        : '${account.pubkey} cannot sign';
    return RelayPublishOutcome(
      RelayPublishStatus.authRefused,
      message: 'error: auth connection failed: $reason',
    );
  }

  static RelayPublishOutcome _notSent(String reason) =>
      RelayPublishOutcome(RelayPublishStatus.notSent, message: reason);
}
