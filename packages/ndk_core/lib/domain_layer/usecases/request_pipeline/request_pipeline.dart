import 'dart:async';

import '../../entities/request_pipeline/request_pipeline_entities.dart';
import '../broadcast_pipeline/pausable_deadline.dart';
import 'cache_stage.dart';
import 'collector.dart';
import 'dedup_cache.dart';
import 'request_coordinator.dart';
import 'routing_policy.dart';

/// Orchestrates the new request pipeline entirely with streams:
///
/// cache stream -> routing policy stream -> plan inputs to collector ->
/// coordinator results -> collector output stream -> dedup -> user stream.
///
/// The collector remains the single source of truth for completion and emits
/// the only coordinator directives and terminal event. This class only wires
/// the streams together and owns request-lifetime resources (timer, sinks).
class RequestPipeline {
  final CacheStage cacheStage;
  final RequestRoutingPolicy routingPolicy;
  final RequestCoordinator Function(
    PipelineSinks sinks,
    RequestDescriptor request,
  )
  coordinatorFactory;
  final bool reEmitOnAdditionalSource;

  RequestPipeline({
    CacheStage? cacheStage,
    required this.routingPolicy,
    required this.coordinatorFactory,
    this.reEmitOnAdditionalSource = false,
  }) : cacheStage = cacheStage ?? const CacheStage();

  /// Runs [request] until it ends or is cancelled.
  ///
  /// [routingPolicy] chooses its relays instead of the one of this pipeline.
  ///
  /// The timeout normally ends with the request. Pass [delivered] to keep it
  /// running until that completes, for a caller that still has to process the
  /// events. [onDeliveryTimeout] is called if it passes after the terminal event.
  PipelineHandle start(
    RequestDescriptor request, {
    RequestRoutingPolicy? routingPolicy,
    void Function(TerminalEvent)? onTerminal,
    Future<void>? delivered,
    void Function()? onDeliveryTimeout,
  }) {
    final trace = RequestTrace();
    final userController = StreamController<DeliverableEvent>.broadcast();
    final dedup = RequestDedupCache(
      reEmitOnAdditionalSource: reEmitOnAdditionalSource,
    );

    // Telemetry/control streams exposed through the handle. They are broadcast
    // so integrators can observe the stream construct without stealing events.
    final plans = StreamController<ExecutionPlan>.broadcast();
    final coordinatorResults = StreamController<CoordinatorResult>.broadcast();
    final directives = StreamController<CoordinatorDirective>.broadcast();
    final replans = StreamController<ReplanRequest>.broadcast();
    final terminals = StreamController<TerminalEvent>.broadcast();

    final routingInputs = StreamController<PlanningInput>();

    var terminated = false;
    var tornDown = false;
    PausableDeadline? deadline;
    StreamSubscription<CacheStageEvent>? cacheSubscription;
    StreamSubscription<PlanningOutput>? routeSubscription;
    StreamSubscription<CollectorOutput>? collectorSubscription;

    RequestCoordinator? coordinator;
    Future<void> commandChain = Future.value();
    Future<void> teardownInFlight = Future.value();

    void deliver(DeliverableEvent e) {
      if (terminated) return;
      for (final item in dedup.accept(e.event, e.provenance)) {
        if (!userController.isClosed) userController.add(item);
      }
    }

    late final Collector collector;

    Future<void> runNow(Future<void> Function() action) async {
      try {
        await action();
      } catch (e, st) {
        trace.add('pipeline', 'CommandError', {
          'error': e.toString(),
          'stack': st.toString(),
        });
        if (!terminated) {
          collector.timeout(reason: 'coordinator error: $e');
        }
      }
    }

    void runCommand(Future<void> Function() action) {
      commandChain = commandChain.then((_) => runNow(action));
    }

    Future<void> finish(TerminalEvent terminal) async {
      if (terminated) return;
      terminated = true;
      final endedEarly =
          terminal.kind == TerminalKind.timedOut ||
          terminal.kind == TerminalKind.cancelled;
      if (delivered == null || endedEarly) {
        deadline?.cancel();
      } else {
        unawaited(delivered.whenComplete(() => deadline?.cancel()));
      }
      trace.add('pipeline', 'Terminal', {'kind': terminal.kind.name});
      dedup.close();

      onTerminal?.call(terminal);
      if (!terminals.isClosed) terminals.add(terminal);

      // Defensive teardown: the collector normally emits this directive first;
      // keeping it here also covers internal stream errors. teardown is
      // idempotent in the coordinator.
      final c = coordinator;
      if (c != null) {
        runCommand(() async {
          await teardownInFlight;
          await c.teardown(request.requestId, reason: terminal.kind.name);
          c.dispose();
        });
      }

      await cacheSubscription?.cancel();
      // Close the source first: an async* policy waiting on this controller
      // cannot complete cancellation while the controller remains open.
      if (!routingInputs.isClosed) routingInputs.close();
      await routeSubscription?.cancel();
      await collector.dispose();
      await collectorSubscription?.cancel();
      if (!userController.isClosed) await userController.close();
      if (!plans.isClosed) await plans.close();
      if (!coordinatorResults.isClosed) await coordinatorResults.close();
      if (!directives.isClosed) await directives.close();
      if (!replans.isClosed) await replans.close();
      if (!terminals.isClosed) await terminals.close();
    }

    collector = Collector(request: request, trace: trace);

    final timeout = request.timeoutDuration;
    if (timeout != null) {
      deadline = PausableDeadline(timeout, () {
        if (!terminated) {
          collector.timeout(
            reason: 'request timed out after ${timeout.inMilliseconds}ms',
          );
        } else {
          onDeliveryTimeout?.call();
        }
      });
    }

    coordinator = coordinatorFactory(
      PipelineSinks(
        pushResult: (result) {
          if (terminated) return;
          if (!coordinatorResults.isClosed) coordinatorResults.add(result);
          collector.onCoordinatorResult(result);
        },
        timeout: deadline,
      ),
      request,
    );
    coordinator.registerRequest(request);

    collectorSubscription = collector.outputs.listen(
      (output) {
        if (output is DeliverOutput) {
          deliver(output.event);
          return;
        }
        if (output is DirectiveOutput) {
          if (!directives.isClosed) directives.add(output.directive);
          final directive = output.directive;
          final c = coordinator;
          if (c == null) return;
          if (directive is ApplyPlanDirective) {
            runCommand(() async {
              if (!tornDown && !terminated) await c.execute(directive.plan);
            });
          } else if (directive is TeardownDirective) {
            tornDown = true;
            teardownInFlight = runNow(
              () => c.teardown(directive.requestId, reason: directive.reason),
            );
          }
          return;
        }
        if (output is ReplanRequestedOutput) {
          if (terminated || routingInputs.isClosed) return;
          if (!replans.isClosed) replans.add(output.request);
          routingInputs.add(
            ReplanPlanningInput(
              request: request,
              replan: output.request,
              trace: trace,
            ),
          );
          return;
        }
        if (output is TerminalOutput) {
          unawaited(finish(output.terminal));
        }
      },
      onError: (Object error, StackTrace stack) {
        trace.add('pipeline', 'CollectorStreamError', {
          'error': error.toString(),
          'stack': stack.toString(),
        });
        unawaited(
          finish(
            TerminalEvent(
              TerminalKind.failed,
              message: 'collector stream error: $error',
              error: error,
            ),
          ),
        );
      },
    );

    routeSubscription = (routingPolicy ?? this.routingPolicy)
        .route(routingInputs.stream)
        .listen(
          (output) {
            if (terminated) return;
            if (output is PlanProduced) {
              if (!plans.isClosed) plans.add(output.plan);
              collector.addPlan(output.plan);
              return;
            }
            if (output is PlanNotProduced) {
              trace.add('pipeline', 'PlanNotProduced', {
                'reason': output.request.reason,
                'fromPlanVersion': output.request.fromPlanVersion,
              });
              collector.onReplanNotProduced(output.request);
            }
          },
          onError: (Object error, StackTrace stack) {
            trace.add('pipeline', 'RoutingStreamError', {
              'error': error.toString(),
              'stack': stack.toString(),
            });
            if (!terminated) {
              unawaited(
                finish(
                  TerminalEvent(
                    TerminalKind.failed,
                    message: 'routing stream error: $error',
                    error: error,
                  ),
                ),
              );
            }
          },
        );

    cacheSubscription = cacheStage
        .watch(request: request, trace: trace)
        .listen(
          (event) {
            if (terminated) return;
            if (event is CacheHitEvent) {
              deliver(
                DeliverableEvent(
                  event: event.event,
                  provenance: event.provenance,
                ),
              );
              return;
            }
            if (event is CacheLookupCompletedEvent && !routingInputs.isClosed) {
              routingInputs.add(
                InitialPlanningInput(
                  request: request,
                  cache: event.result,
                  trace: trace,
                ),
              );
            }
          },
          onError: (Object error, StackTrace stack) {
            trace.add('pipeline', 'CacheStreamError', {
              'error': error.toString(),
              'stack': stack.toString(),
            });
            if (!terminated) {
              collector.timeout(reason: 'cache stream error: $error');
            }
          },
        );

    trace.add('pipeline', 'Start', {
      'requestId': request.requestId,
      'kind': request.kind.name,
    });

    deadline?.start();

    return PipelineHandle(
      requestId: request.requestId,
      stream: userController.stream,
      trace: trace,
      plans: plans.stream,
      coordinatorResults: coordinatorResults.stream,
      directives: directives.stream,
      replanRequests: replans.stream,
      terminals: terminals.stream,
      cancel: () async {
        final reason = terminated ? 'cancel_after_terminal' : 'user_cancel';
        tornDown = true;
        if (!terminated) collector.cancel();
        try {
          await coordinator?.teardown(request.requestId, reason: reason);
        } catch (e, st) {
          trace.add('pipeline', 'CommandError', {
            'error': e.toString(),
            'stack': st.toString(),
          });
          rethrow;
        }
      },
      pushCoordinatorResult: (result) {
        if (terminated) return;
        if (!coordinatorResults.isClosed) coordinatorResults.add(result);
        collector.onCoordinatorResult(result);
      },
      pushPlan: (plan) {
        if (terminated || routingInputs.isClosed) return;
        if (!plans.isClosed) plans.add(plan);
        collector.addPlan(plan);
      },
      isTerminal: () => collector.isTerminal,
    );
  }
}

/// Handle returned to callers/integrators.
class PipelineHandle {
  final String requestId;
  final Stream<DeliverableEvent> stream;
  final RequestTrace trace;
  final Future<void> Function() cancel;
  final void Function(CoordinatorResult result) pushCoordinatorResult;
  final void Function(ExecutionPlan plan) pushPlan;
  final bool Function() isTerminal;

  /// Stream views of the pipeline construct for observability/integration.
  final Stream<ExecutionPlan> plans;
  final Stream<CoordinatorResult> coordinatorResults;
  final Stream<CoordinatorDirective> directives;
  final Stream<ReplanRequest> replanRequests;
  final Stream<TerminalEvent> terminals;

  PipelineHandle({
    required this.requestId,
    required this.stream,
    required this.trace,
    required this.cancel,
    required this.pushCoordinatorResult,
    required this.pushPlan,
    required this.isTerminal,
    required this.plans,
    required this.coordinatorResults,
    required this.directives,
    required this.replanRequests,
    required this.terminals,
  });
}
