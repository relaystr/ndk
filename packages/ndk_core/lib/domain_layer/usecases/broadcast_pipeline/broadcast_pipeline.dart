import 'dart:async';

import '../../../shared/logger/logger.dart';
import '../../entities/auth_policy.dart';
import '../../entities/broadcast_pipeline/broadcast_pipeline_entities.dart';
import '../../entities/broadcast_response.dart';
import '../../entities/nip_01_event.dart';
import '../../entities/relay_publish_outcome.dart';
import '../../entities/request_pipeline/request_trace.dart';
import '../../repositories/event_signer.dart';
import '../request_pipeline/pipeline_auth.dart';
import '../request_pipeline/pipeline_connection_pool.dart';
import 'broadcast_collector.dart';
import 'broadcast_coordinator.dart';
import 'broadcast_routing_policy.dart';
import 'pausable_deadline.dart';

/// Publishes events without an engine: sign, plan, send, collect.
///
/// It shares [pool] and [auth] with the request pipeline.
class BroadcastPipeline {
  /// connections events are sent on
  final PipelineRelayPool pool;

  /// NIP-42 state of those connections
  final PipelineAuth auth;

  /// chooses the relays of every broadcast
  final BroadcastRoutingPolicy routingPolicy;

  /// how many relays one broadcast works on at the same time
  final int maxConcurrentTargets;

  /// asked before each send, once the connection is open
  final BroadcastSkipCheck? skipCheck;

  final Set<_BroadcastRun> _runs = {};
  int _sequence = 0;
  bool _disposed = false;

  /// creates a new [BroadcastPipeline]
  BroadcastPipeline({
    required this.pool,
    required this.auth,
    required this.routingPolicy,
    this.maxConcurrentTargets = 50,
    this.skipCheck,
  });

  /// Publishes [event], signed with [signer] first when it has no signature.
  ///
  /// [explicitRelays] are the only relays used when given, an empty list
  /// publishes nowhere. [timeout] starts once the event is signed and stands
  /// still while an `AuthHandler` decides. [considerDonePercent] is the share of
  /// relays, from 0 to 1, that have to answer before the response completes; the
  /// others are still sent to until [timeout]. [relatedEvents] only help
  /// routing, see [BroadcastDescriptor.relatedEvents].
  ///
  /// It returns at once. A failure to sign or to plan completes
  /// [NdkBroadcastResponse.broadcastDoneFuture] with an error, a failure at a
  /// relay is part of the result.
  NdkBroadcastResponse broadcast({
    required Nip01Event event,
    required Duration timeout,
    EventSigner? signer,
    Iterable<String>? explicitRelays,
    double considerDonePercent = 1,
    AuthPolicy? auth,
    Iterable<Nip01Event> relatedEvents = const [],
  }) {
    final collector = BroadcastCollector(
      considerDonePercent: considerDonePercent,
      explicitRelays: explicitRelays,
    );
    final broadcastId = '${event.id}:${++_sequence}';
    final permitted = explicitRelays?.toList();

    Future<void> run() async {
      final Nip01Event signed;
      try {
        signed = await _sign(event, signer);
      } catch (e, stackTrace) {
        collector
          ..fail(e, stackTrace)
          ..end();
        return;
      }
      if (_disposed) {
        collector.end();
        return;
      }
      collector.eventSigned(signed);
      final run = _BroadcastRun(
        pipeline: this,
        broadcast: BroadcastDescriptor(
          broadcastId: broadcastId,
          event: signed,
          explicitRelays: permitted,
          auth: auth,
          timeout: timeout,
          relatedEvents: relatedEvents,
        ),
        collector: collector,
        timeout: timeout,
      );
      _runs.add(run);
      run.start();
    }

    unawaited(run());
    return NdkBroadcastResponse(
      publishEvent: event,
      broadcastDoneStream: collector.updates,
      broadcastDoneFuture: collector.done,
      deliveryUpdates: collector.deliveryUpdates,
      deliveryDone: collector.deliveryDone,
    );
  }

  /// Where [event] would be sent now, without sending it. Null when routing has
  /// no answer within [timeout].
  Future<BroadcastPlan?> plan({
    required Nip01Event event,
    required Duration timeout,
    AuthPolicy? auth,
    Iterable<Nip01Event> relatedEvents = const [],
  }) async {
    if (_disposed) return null;
    final input = InitialBroadcastPlanningInput(
      broadcast: BroadcastDescriptor(
        broadcastId: '${event.id}:${++_sequence}',
        event: event,
        auth: auth,
        timeout: timeout,
        relatedEvents: relatedEvents,
      ),
      trace: RequestTrace(),
    );
    try {
      final output = await routingPolicy
          .route(Stream.value(input))
          .first
          .timeout(timeout);
      return switch (output) {
        BroadcastPlanProduced(:final plan) => plan,
        BroadcastPlanNotProduced() => null,
      };
    } catch (error, stackTrace) {
      Logger.log.w(
        () => 'could not plan a broadcast',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  static Future<Nip01Event> _sign(Nip01Event event, EventSigner? signer) async {
    if (event.sig != null) return event;
    if (signer == null) {
      throw StateError('cannot broadcast an unsigned event without a signer');
    }
    return signer.sign(event);
  }

  /// Ends every broadcast with the outcomes known so far. Call this before the
  /// connections of [pool] are closed.
  void dispose() {
    _disposed = true;
    for (final run in _runs.toList()) {
      run.end();
    }
  }
}

class _BroadcastRun {
  final BroadcastPipeline pipeline;
  final BroadcastDescriptor broadcast;
  final BroadcastCollector collector;
  final Duration timeout;

  final RequestTrace _trace = RequestTrace();
  final StreamController<BroadcastPlanningInput> _planningInputs =
      StreamController();
  late final PausableDeadline _deadline = PausableDeadline(timeout, end);
  StreamSubscription<BroadcastPlanningOutput>? _planning;
  bool _ended = false;

  late final BroadcastCoordinator _coordinator = BroadcastCoordinator(
    pool: pipeline.pool,
    auth: pipeline.auth,
    broadcast: broadcast,
    answerTimeout: timeout,
    maxConcurrentTargets: pipeline.maxConcurrentTargets,
    skipCheck: pipeline.skipCheck,
    pausing: _deadline,
    onOutcome: _onOutcome,
  );

  _BroadcastRun({
    required this.pipeline,
    required this.broadcast,
    required this.collector,
    required this.timeout,
  });

  void start() {
    _deadline.start();
    try {
      _planning = pipeline.routingPolicy
          .route(_planningInputs.stream)
          .listen(
            _onPlanningOutput,
            onError: _onPlanningEnded,
            onDone: _onPlanningEnded,
            cancelOnError: true,
          );
    } catch (e, stackTrace) {
      _onPlanningEnded(e, stackTrace);
      return;
    }
    _planningInputs.add(
      InitialBroadcastPlanningInput(broadcast: broadcast, trace: _trace),
    );
  }

  void end() {
    if (_ended) return;
    _ended = true;
    _deadline.cancel();
    _coordinator.stop();
    collector.end();
    pipeline._runs.remove(this);
    _planningInputs.close().ignore();
    _planning?.cancel().ignore();
  }

  void _onPlanningOutput(BroadcastPlanningOutput output) {
    if (_ended) return;
    switch (output) {
      case BroadcastPlanProduced(:final plan):
        _coordinator.execute(plan.planVersion, collector.planProduced(plan));
      case BroadcastPlanNotProduced():
        collector.planNotProduced();
    }
    _endIfSettled();
  }

  void _onPlanningEnded([Object? error, StackTrace? stackTrace]) {
    if (_ended) return;
    if (error != null) {
      Logger.log.w(() => 'broadcast routing policy failed: $error');
    }
    collector.planningEnded(error, stackTrace);
    _endIfSettled();
  }

  void _onOutcome(
    String planVersion,
    BroadcastTarget target,
    RelayPublishOutcome outcome,
  ) {
    if (_ended) return;
    if (collector.resolve(target.relayUrl, outcome)) {
      _planningInputs.add(
        FollowUpBroadcastPlanningInput(
          broadcast: broadcast,
          trace: _trace,
          fromPlanVersion: planVersion,
          failedTarget: target,
          outcome: outcome,
          attemptedRelays: collector.attemptedRelays,
        ),
      );
    }
    _endIfSettled();
  }

  void _endIfSettled() {
    if (collector.isSettled) end();
  }
}
