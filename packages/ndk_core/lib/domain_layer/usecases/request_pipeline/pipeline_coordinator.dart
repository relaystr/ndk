import 'dart:async';

import '../../../data_layer/models/request_pipeline/request_pipeline_models.dart';
import '../../../shared/helpers/relay_helper.dart';
import '../../../shared/nips/nip01/helpers.dart';
import '../../entities/account.dart';
import '../../entities/auth_policy.dart';
import '../../entities/filter.dart';
import '../../entities/nip_01_event.dart';
import '../../entities/relay_connection_key.dart';
import '../../entities/relay_request_outcome.dart';
import '../../entities/request_pipeline/request_pipeline_entities.dart';
import 'pipeline_auth.dart';
import 'pipeline_connection_pool.dart';
import 'request_coordinator.dart';

/// Reports how one wire REQ ended, for the public relay-outcomes API.
typedef PipelineRelayOutcomeCallback = void Function(
  String requestId,
  RelayConnectionKey key,
  List<Filter> filters,
  RelayRequestStatus status, {
  String? message,
});

/// Request coordinator for the standalone pipeline transport.
///
/// It uses [PipelineRelayPool] for NIP-01 frames and [PipelineAuth] for NIP-42
/// state. Neither the pool nor the coordinator depends on `RelayManager`.
/// Completion remains the collector's responsibility.
class PipelineCoordinator implements RequestCoordinator {
  final PipelineRelayPool pool;
  final PipelineAuth auth;
  final PipelineSinks sinks;
  final PipelineRelayOutcomeCallback? onRelayOutcome;

  final Map<String, Map<int, PipelineRelayRequest>> _active = {};
  final Map<String, Set<String>> _plansByRequest = {};
  final Set<String> _cancelledRequests = {};
  final Map<String, int> _workInFlight = {};
  final Map<String, RequestDescriptor> _requests = {};

  late final void Function(String relayUrl, String message) _noticeListener;

  PipelineCoordinator({
    required this.pool,
    required this.auth,
    required this.sinks,
    this.onRelayOutcome,
  }) {
    _noticeListener = _onNotice;
    pool.addNoticeListener(_noticeListener);
  }

  @override
  void registerRequest(RequestDescriptor request) {
    _requests[request.requestId] = request;
    _cancelledRequests.remove(request.requestId);
  }

  RequestDescriptor? requestFor(String requestId) => _requests[requestId];

  void _forgetRequest(String requestId) {
    _requests.remove(requestId);
    if (!_workInFlight.containsKey(requestId)) {
      _cancelledRequests.remove(requestId);
    }
  }

  /// Remembers that [requestId] was cancelled for as long as [work] runs.
  Future<void> _track(String requestId, Future<void> Function() work) async {
    _workInFlight.update(requestId, (count) => count + 1, ifAbsent: () => 1);
    try {
      await work();
    } finally {
      final remaining = (_workInFlight[requestId] ?? 1) - 1;
      if (remaining > 0) {
        _workInFlight[requestId] = remaining;
      } else {
        _workInFlight.remove(requestId);
        if (!_requests.containsKey(requestId)) {
          _cancelledRequests.remove(requestId);
        }
      }
    }
  }

  AuthPolicy? _authForPlan(ExecutionPlan plan) =>
      _requests[plan.requestId]?.auth;

  @override
  Future<void> execute(ExecutionPlan plan) async {
    if (_cancelledRequests.contains(plan.requestId)) return;

    _plansByRequest
        .putIfAbsent(plan.requestId, () => <String>{})
        .add(plan.planVersion);
    final slots = _active.putIfAbsent(
      plan.planVersion,
      () => <int, PipelineRelayRequest>{},
    );

    await _track(
      plan.requestId,
      () => Future.wait([
        for (final sub in plan.subrequests)
          _executeSubrequest(plan, sub, slots),
      ]),
    );
  }

  Future<void> _executeSubrequest(
    ExecutionPlan plan,
    PlannedSubrequest sub,
    Map<int, PipelineRelayRequest> slots,
  ) async {
    try {
      if (_cancelledRequests.contains(plan.requestId)) return;
      final existing = slots[sub.index];
      if (existing != null) {
        pool.sendClose(existing);
        pool.unregister(existing.wireId);
      }

      final binding = await _bindingFor(plan, sub);
      if (_cancelledRequests.contains(plan.requestId)) return;
      if (binding == null) {
        final url = cleanRelayUrl(sub.targetRelay) ?? sub.targetRelay;
        _reportOutcomeFor(
          plan.requestId,
          RelayConnectionKey.anonymous(url),
          sub.filters,
          RelayRequestStatus.notSent,
          message: 'authentication was not allowed',
        );
        _emitResult(
          requestId: plan.requestId,
          planVersion: plan.planVersion,
          index: sub.index,
          total: sub.total,
          wireId: _wireId(
            plan.requestId,
            plan.planVersion,
            sub.index,
            sub.total,
          ),
          relayUrl: url,
          kind: CoordinatorResultKind.notSent,
          message: 'authentication was not allowed',
        );
        return;
      }

      slots[sub.index] = binding;
      pool.register(binding);
      _reportOutcome(binding, RelayRequestStatus.pending);

      final failure = await pool.sendReq(binding);
      if (_cancelledRequests.contains(plan.requestId)) return;
      if (failure != null) {
        // Outcomes are published before the collector can tear the plan down.
        _reportOutcome(binding, RelayRequestStatus.notSent, message: failure);
        _emit(binding, CoordinatorResultKind.notSent, message: failure);
        return;
      }
      _emit(binding, CoordinatorResultKind.dispatched);
    } catch (e) {
      _emitResult(
        requestId: plan.requestId,
        planVersion: plan.planVersion,
        index: sub.index,
        total: sub.total,
        wireId: _wireId(plan.requestId, plan.planVersion, sub.index, sub.total),
        relayUrl: cleanRelayUrl(sub.targetRelay) ?? sub.targetRelay,
        kind: CoordinatorResultKind.error,
        message: '$e',
        error: e,
      );
    }
  }

  @override
  Future<void> teardown(String requestId, {String? reason}) async {
    _cancelledRequests.add(requestId);
    final versions = _plansByRequest.remove(requestId) ?? const <String>{};
    for (final version in versions) {
      final slots = _active.remove(version);
      if (slots == null) continue;
      for (final binding in slots.values) {
        pool.sendClose(binding);
        pool.unregister(binding.wireId);
      }
    }
    _forgetRequest(requestId);
  }

  @override
  void dispose() => pool.removeNoticeListener(_noticeListener);

  void _onNotice(String relayUrl, String message) {
    for (final slots in _active.values) {
      for (final binding in slots.values) {
        if (binding.relayUrl == relayUrl) {
          _emit(binding, CoordinatorResultKind.notice, message: message);
        }
      }
    }
  }

  Future<PipelineRelayRequest?> _bindingFor(
    ExecutionPlan plan,
    PlannedSubrequest sub,
  ) async {
    final authPolicy = _authForPlan(plan);
    final url = cleanRelayUrl(sub.targetRelay) ?? sub.targetRelay.trim();
    final key = await auth.initialKeyFor(
      url,
      authPolicy,
      pausing: sinks.timeout,
    );
    if (key == null) return null;

    final wireId = _wireId(
      plan.requestId,
      plan.planVersion,
      sub.index,
      sub.total,
    );
    final closeOnEose =
        plan.completionContract.overall ==
        OverallDoneCriteria.allAccountedAndNoPendingFollowUp;

    void emit(
      CoordinatorResultKind kind, {
      Nip01Event? event,
      String? message,
      Object? error,
    }) => _emitResult(
      requestId: plan.requestId,
      planVersion: plan.planVersion,
      index: sub.index,
      total: sub.total,
      wireId: wireId,
      relayUrl: url,
      kind: kind,
      event: event,
      message: message,
      error: error,
    );

    return PipelineRelayRequest(
      requestId: plan.requestId,
      planVersion: plan.planVersion,
      subrequestIndex: sub.index,
      subrequestTotal: sub.total,
      wireId: wireId,
      key: key,
      filters: List<Filter>.unmodifiable(
        sub.filters.map((filter) => filter.clone()).toList(),
      ),
      auth: authPolicy,
      closeOnEose: closeOnEose,
      onEvent: (event, relayUrl) =>
          emit(CoordinatorResultKind.event, event: event),
      onEose: (relayUrl) {
        _reportStatus(plan, sub, RelayRequestStatus.eose);
        emit(CoordinatorResultKind.eose);
      },
      onClosed: (message, relayUrl) =>
          _onClosed(plan, sub, wireId, url, message),
      onError: (error, relayUrl) {
        _reportStatus(
          plan,
          sub,
          RelayRequestStatus.disconnected,
          message: '$error',
        );
        emit(CoordinatorResultKind.error, message: '$error', error: error);
      },
    );
  }

  void _onClosed(
    ExecutionPlan plan,
    PlannedSubrequest sub,
    String wireId,
    String url,
    String? message,
  ) {
    final binding = _active[plan.planVersion]?[sub.index];
    if (binding == null) return;

    if (message != null &&
        message.startsWith('auth-required') &&
        !binding.sentAuthenticated) {
      final account = auth.accountForAuth(binding.auth);
      if (account != null && account.signer.canSign()) {
        _emit(binding, CoordinatorResultKind.auth, message: message);
        unawaited(
          _track(
            plan.requestId,
            () => _retryAuthenticated(plan, sub, binding, url, account),
          ),
        );
        return;
      }
    }

    _reportStatus(plan, sub, RelayRequestStatus.closed, message: message);
    _emitResult(
      requestId: plan.requestId,
      planVersion: plan.planVersion,
      index: sub.index,
      total: sub.total,
      wireId: wireId,
      relayUrl: url,
      kind: CoordinatorResultKind.closed,
      message: message,
    );
  }

  Future<void> _retryAuthenticated(
    ExecutionPlan plan,
    PlannedSubrequest sub,
    PipelineRelayRequest binding,
    String url,
    Account account,
  ) async {
    final target = binding.key.isAnonymous
        ? await auth.openBound(url, account, pausing: sinks.timeout)
        : binding.key;
    if (target == null) {
      _emitResult(
        requestId: plan.requestId,
        planVersion: plan.planVersion,
        index: sub.index,
        total: sub.total,
        wireId: binding.wireId,
        relayUrl: url,
        kind: CoordinatorResultKind.closed,
        message: 'auth-required: no authenticated connection could be opened',
      );
      return;
    }
    if (_cancelledRequests.contains(plan.requestId)) return;

    final retry = PipelineRelayRequest(
      requestId: binding.requestId,
      planVersion: binding.planVersion,
      subrequestIndex: binding.subrequestIndex,
      subrequestTotal: binding.subrequestTotal,
      wireId: binding.wireId,
      key: target,
      filters: binding.filters,
      auth: binding.auth,
      closeOnEose: binding.closeOnEose,
      onEvent: binding.onEvent,
      onEose: binding.onEose,
      onClosed: binding.onClosed,
      onError: binding.onError,
    );
    pool.register(retry);
    _active[plan.planVersion]?[sub.index] = retry;

    if (!binding.key.isAnonymous) {
      final generation = auth.generationOf(target);
      final accepted = await _authenticate(target);
      if (_cancelledRequests.contains(plan.requestId)) return;
      if (!accepted) {
        // A connection that was replaced meanwhile replays the request.
        if (auth.isCurrentGeneration(target, generation)) {
          _emitResult(
            requestId: plan.requestId,
            planVersion: plan.planVersion,
            index: sub.index,
            total: sub.total,
            wireId: binding.wireId,
            relayUrl: url,
            kind: CoordinatorResultKind.closed,
            message: 'auth-required: authentication failed',
          );
        }
        return;
      }
    }

    // A connection just bound sends first: some relays only issue the AUTH
    // challenge after seeing a REQ, and their refusal ends up here again.
    final failure = await pool.sendReq(retry);
    if (_cancelledRequests.contains(plan.requestId)) return;
    if (failure != null) {
      // A connection that dropped meanwhile replays the request.
      if (retry.sent || pool.isReconnecting(target)) return;
      _emitResult(
        requestId: plan.requestId,
        planVersion: plan.planVersion,
        index: sub.index,
        total: sub.total,
        wireId: binding.wireId,
        relayUrl: url,
        kind: CoordinatorResultKind.notSent,
        message: failure,
      );
    }
  }

  /// The signer may be a person or a remote device, so its answer does not count
  /// towards the timeout of the request.
  Future<bool> _authenticate(RelayConnectionKey key) async {
    sinks.timeout?.pauseTimeout();
    try {
      return await auth.authenticateConnection(key);
    } finally {
      sinks.timeout?.resumeTimeout();
    }
  }

  void _emit(
    PipelineRelayRequest binding,
    CoordinatorResultKind kind, {
    Nip01Event? event,
    String? message,
    Object? error,
  }) => _emitResult(
    requestId: binding.requestId,
    planVersion: binding.planVersion,
    index: binding.subrequestIndex,
    total: binding.subrequestTotal,
    wireId: binding.wireId,
    relayUrl: binding.relayUrl,
    kind: kind,
    event: event,
    message: message,
    error: error,
  );

  void _emitResult({
    required String requestId,
    required String planVersion,
    required int index,
    required int total,
    required String wireId,
    required String relayUrl,
    required CoordinatorResultKind kind,
    Nip01Event? event,
    String? message,
    Object? error,
  }) {
    if (_cancelledRequests.contains(requestId)) return;
    sinks.pushResult(
      CoordinatorResult(
        requestId: requestId,
        planVersion: planVersion,
        subrequestIndex: index,
        subrequestTotal: total,
        relayUrl: relayUrl,
        kind: kind,
        event: event,
        message: message,
        error: error,
      ),
    );
  }

  void _reportOutcome(
    PipelineRelayRequest binding,
    RelayRequestStatus status, {
    String? message,
  }) => _reportOutcomeFor(
    binding.requestId,
    binding.key,
    binding.filters,
    status,
    message: message,
  );

  void _reportOutcomeFor(
    String requestId,
    RelayConnectionKey key,
    List<Filter> filters,
    RelayRequestStatus status, {
    String? message,
  }) {
    onRelayOutcome?.call(requestId, key, filters, status, message: message);
  }

  void _reportStatus(
    ExecutionPlan plan,
    PlannedSubrequest sub,
    RelayRequestStatus status, {
    String? message,
  }) {
    final binding = _active[plan.planVersion]?[sub.index];
    if (binding != null) _reportOutcome(binding, status, message: message);
  }

  /// Keeps the NIP-01 id stable for the common one-relay case, and adds the
  /// plan version/index when a plan fans out to several relays.
  String _wireId(String requestId, String planVersion, int index, int total) {
    if (index == 1 && total == 1 && planVersion.endsWith(':initial')) {
      return requestId.length <= 64
          ? requestId
          : Helpers.getSecureRandomHex(16);
    }
    final suffix = '-$index-$total';
    final base = planVersion.length <= 64 - suffix.length
        ? planVersion
        : '${planVersion.substring(0, 64 - suffix.length - 8)}-${Helpers.getSecureRandomHex(4)}';
    return '$base$suffix';
  }
}
