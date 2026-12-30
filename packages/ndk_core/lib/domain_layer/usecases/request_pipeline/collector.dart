import 'dart:async';

import '../../entities/request_pipeline/request_pipeline_entities.dart';

/// Hook executor abstraction. Hooks may be asynchronous; the collector awaits
/// them while processing its input stream, preserving result ordering.
class HookRunner {
  const HookRunner();

  /// Baseline hook evaluation: classify by result kind; policies decide completeness.
  Future<HookOutcome> evaluate(CoordinatorResult result) async {
    switch (result.kind) {
      case CoordinatorResultKind.event:
        return const HookOutcome.complete(HookType.onData);
      case CoordinatorResultKind.eose:
        // EOSE without data can be treated as empty observation for the subrequest.
        return const HookOutcome.complete(HookType.onEmpty);
      case CoordinatorResultKind.closed:
      case CoordinatorResultKind.error:
      case CoordinatorResultKind.timeout:
      case CoordinatorResultKind.notSent:
        // Default: error-like outcomes are non-complete, require follow-up per policy.
        return HookOutcome.nonComplete(
          HookType.onErr,
          reason: result.message ?? result.kind.name,
          control: HookControlDecision.replan,
        );
      case CoordinatorResultKind.notice:
        return const HookOutcome.complete(HookType.onData);
      case CoordinatorResultKind.dispatched:
      case CoordinatorResultKind.auth:
        return const HookOutcome.complete(HookType.onData);
    }
  }
}

enum _SlotState { pending, accounted }

class _PlanObligation {
  final ExecutionPlan plan;
  final int depth;
  final Map<int, _SlotState> slots = <int, _SlotState>{};
  final Set<int> requestedFollowUps = {};
  final Set<int> openFollowUps = {};
  bool failedForGood = false;

  _PlanObligation(this.plan, {required this.depth}) {
    for (final s in plan.subrequests) {
      slots[s.index] = _SlotState.pending;
    }
  }

  bool get allAccounted =>
      slots.isNotEmpty && slots.values.every((s) => s == _SlotState.accounted);

  bool get hasNonComplete => failedForGood || openFollowUps.isNotEmpty;

  void followUpEnded(int? subrequestIndex) => subrequestIndex == null
      ? openFollowUps.clear()
      : openFollowUps.remove(subrequestIndex);

  bool get isEmptyPlan => plan.expectedSubrequestCount == 0;

  int get accountedCount =>
      slots.values.where((s) => s == _SlotState.accounted).length;
}

/// Collector: single source of truth for request completion/stream closing.
///
/// The collector is a stream state machine: [addPlan], [onCoordinatorResult],
/// [cancel], and [timeout] all enqueue immutable [CollectorInput]s, and
/// [outputs] emits deliveries, coordinator directives, replan requests, and the
/// single terminal event. The routing policy defines "done" on each plan; the
/// collector checks it and is the only component allowed to close the request.
class Collector {
  final RequestDescriptor request;
  final RequestTrace trace;
  final HookRunner hookRunner;

  /// How many plans may follow one another, each to make up for a failure of
  /// the one before. Failures beyond that are accepted.
  final int maxReplanDepth;

  final StreamController<CollectorInput> _inputs =
      StreamController<CollectorInput>();
  final StreamController<CollectorOutput> _outputs =
      StreamController<CollectorOutput>.broadcast();
  late final StreamSubscription<CollectorOutput> _processing;

  // stack-like obligations (LIFO semantics for follow-ups)
  final List<_PlanObligation> _stack = <_PlanObligation>[];
  bool _terminalEmitted = false;
  bool _cancelRequested = false;
  bool _timeoutRequested = false;

  Collector({
    required this.request,
    required this.trace,
    this.hookRunner = const HookRunner(),
    this.maxReplanDepth = 10,
  }) {
    _processing = _run(_inputs.stream).listen(
      _outputs.add,
      onError: (Object error, StackTrace stack) {
        trace.add('collector', 'CollectorStreamError', {
          'error': error.toString(),
        });
        for (final output in _terminalOutputs(
          TerminalEvent(
            TerminalKind.failed,
            message: 'collector error: $error',
            error: error,
          ),
        )) {
          if (!_outputs.isClosed) _outputs.add(output);
        }
      },
      onDone: () {
        if (!_outputs.isClosed) _outputs.close();
      },
    );
  }

  Stream<CollectorOutput> get outputs => _outputs.stream;

  bool get isTerminal => _terminalEmitted;

  void addPlan(ExecutionPlan plan) {
    if (_terminalEmitted || _inputs.isClosed) return;
    _inputs.add(AddPlanInput(plan));
  }

  void onCoordinatorResult(CoordinatorResult result) {
    if (_terminalEmitted || _inputs.isClosed) return;
    _inputs.add(CoordinatorResultInput(result));
  }

  void onReplanNotProduced(ReplanRequest request) {
    if (_terminalEmitted || _inputs.isClosed) return;
    _inputs.add(ReplanNotProducedInput(request));
  }

  void cancel({String reason = 'user_cancel'}) {
    if (_terminalEmitted || _cancelRequested || _inputs.isClosed) return;
    _cancelRequested = true;
    _inputs.add(CancelInput(reason));
  }

  void timeout({String reason = 'timeout'}) {
    if (_terminalEmitted || _timeoutRequested || _inputs.isClosed) return;
    _timeoutRequested = true;
    _inputs.add(TimeoutInput(reason));
  }

  Future<void> dispose() async {
    if (!_inputs.isClosed) _inputs.close();
    await _processing.cancel();
    if (!_outputs.isClosed) await _outputs.close();
  }

  Stream<CollectorOutput> _run(Stream<CollectorInput> inputs) async* {
    await for (final input in inputs) {
      if (_terminalEmitted) break;
      yield* _handle(input);
    }
  }

  Stream<CollectorOutput> _handle(CollectorInput input) async* {
    if (input is AddPlanInput) {
      yield* _handlePlan(input.plan);
      return;
    }
    if (input is CoordinatorResultInput) {
      yield* _handleResult(input.result);
      return;
    }
    if (input is ReplanNotProducedInput) {
      yield* _stream(_handleReplanNotProduced(input.request));
      return;
    }
    if (input is CancelInput) {
      trace.add('collector', 'UserCancelled', {'reason': input.reason});
      yield* _stream(
        _terminalOutputs(
          TerminalEvent(TerminalKind.cancelled, message: input.reason),
        ),
      );
      return;
    }
    if (input is TimeoutInput) {
      trace.add('collector', 'Timeout', {'reason': input.reason});
      yield* _stream(
        _terminalOutputs(
          TerminalEvent(TerminalKind.timedOut, message: input.reason),
        ),
      );
    }
  }

  Stream<CollectorOutput> _handlePlan(ExecutionPlan plan) async* {
    if (_terminalEmitted) return;
    if (_findObligation(plan.planVersion) != null) {
      trace.add('collector', 'DuplicatePlanIgnored', {
        'planVersion': plan.planVersion,
      });
      return;
    }

    _stack.add(
      _PlanObligation(plan, depth: (_followedUpBy(plan)?.depth ?? -1) + 1),
    );
    trace.add('collector', 'PlanAccepted', {
      'planVersion': plan.planVersion,
      'n': plan.expectedSubrequestCount,
    });

    if (plan.expectedSubrequestCount > 0) {
      yield DirectiveOutput(ApplyPlanDirective(plan));
    }
    yield* _stream(_evaluateTop());
  }

  Stream<CollectorOutput> _handleResult(CoordinatorResult result) async* {
    final obligation = _findObligation(result.planVersion);
    if (obligation == null) {
      trace.add('collector', 'ResultForUnknownPlan', {
        'planVersion': result.planVersion,
        'index': result.subrequestIndex,
      });
      return;
    }

    // Deliver data events immediately (dedup happens downstream).
    if (result.kind == CoordinatorResultKind.event && result.event != null) {
      yield DeliverOutput(
        DeliverableEvent(
          event: result.event!,
          provenance: EventProvenance(
            source: result.relayUrl,
            planVersion: result.planVersion,
            subrequestIndex: result.subrequestIndex,
            subrequestTotal: result.subrequestTotal,
          ),
        ),
      );
    }

    final accounting = _isAccountingResult(result.kind);
    if (accounting && !obligation.slots.containsKey(result.subrequestIndex)) {
      trace.add('collector', 'ResultIndexOutOfScope', {
        'planVersion': result.planVersion,
        'index': result.subrequestIndex,
      });
      return;
    }

    HookOutcome hookOutcome;
    try {
      hookOutcome = await hookRunner.evaluate(result);
    } catch (e, st) {
      trace.add('collector', 'HookError', {
        'error': e.toString(),
        'stack': st.toString(),
      });
      hookOutcome = HookOutcome.nonComplete(
        HookType.onErr,
        reason: 'hook error: $e',
      );
    }

    final policy = obligation.plan.completionContract.policyFor(
      hookOutcome.hookType,
    );
    final hookComplete = policy.isDispositionComplete(hookOutcome.disposition);

    trace.add('collector', 'ResultObserved', {
      'planVersion': result.planVersion,
      'index': result.subrequestIndex,
      'n': result.subrequestTotal,
      'kind': result.kind.name,
      'hook': hookOutcome.hookType.name,
      'disposition': hookOutcome.disposition.name,
      'hookComplete': hookComplete,
    });

    if (accounting) {
      obligation.slots[result.subrequestIndex] = _SlotState.accounted;
    }

    if (!hookComplete) {
      if (policy.requireFollowUpOnNonComplete) {
        yield* _stream(_followUpOutputs(obligation, hookOutcome, result));
      } else {
        obligation.failedForGood = true;
      }
    }

    yield* _stream(_evaluateTop());
  }

  List<CollectorOutput> _handleReplanNotProduced(ReplanRequest request) {
    final fromPlanVersion = request.fromPlanVersion;
    final obligation = fromPlanVersion == null
        ? null
        : _findObligation(fromPlanVersion);
    if (obligation == null || obligation.openFollowUps.isEmpty) {
      return const [];
    }
    obligation.followUpEnded(request.subrequestIndex);
    trace.add('collector', 'FollowUpNotProduced', {
      'planVersion': obligation.plan.planVersion,
      'reason': request.reason,
    });
    return _evaluateTop();
  }

  Stream<CollectorOutput> _stream(List<CollectorOutput> outputs) async* {
    for (final output in outputs) {
      yield output;
    }
  }

  bool _isAccountingResult(CoordinatorResultKind kind) {
    switch (kind) {
      case CoordinatorResultKind.eose:
      case CoordinatorResultKind.closed:
      case CoordinatorResultKind.error:
      case CoordinatorResultKind.timeout:
      case CoordinatorResultKind.notSent:
        return true;
      case CoordinatorResultKind.event:
      case CoordinatorResultKind.dispatched:
      case CoordinatorResultKind.notice:
      case CoordinatorResultKind.auth:
        return false;
    }
  }

  _PlanObligation? _findObligation(String planVersion) {
    for (final o in _stack.reversed) {
      if (o.plan.planVersion == planVersion) return o;
    }
    return null;
  }

  /// The obligation that [plan] makes up for. A follow-up that does not name it
  /// belongs to the last one waiting for a follow-up.
  _PlanObligation? _followedUpBy(ExecutionPlan plan) {
    final followUpTo = plan.followUpTo;
    if (followUpTo != null) {
      return _findObligation(followUpTo.fromPlanVersion ?? '');
    }
    for (final obligation in _stack.reversed) {
      if (obligation.plan.planVersion != plan.planVersion &&
          obligation.openFollowUps.isNotEmpty) {
        return obligation;
      }
    }
    return null;
  }

  List<CollectorOutput> _followUpOutputs(
    _PlanObligation obligation,
    HookOutcome outcome,
    CoordinatorResult result,
  ) {
    // One follow-up request per failed subrequest, however often it fails.
    if (!obligation.requestedFollowUps.add(result.subrequestIndex)) {
      return const [];
    }

    if (obligation.depth >= maxReplanDepth) {
      trace.add('collector', 'ReplanDepthExceeded', {
        'max': maxReplanDepth,
        'planVersion': obligation.plan.planVersion,
      });
      return const [];
    }

    obligation.openFollowUps.add(result.subrequestIndex);
    final req = ReplanRequest(
      requestId: request.requestId,
      fromPlanVersion: obligation.plan.planVersion,
      reason: outcome.reason ?? 'non-complete hook outcome',
      subrequestIndex: result.subrequestIndex,
      relayUrl: result.relayUrl,
      context: {
        'index': result.subrequestIndex,
        'n': result.subrequestTotal,
        'relay': result.relayUrl,
        'hook': outcome.hookType.name,
      },
    );
    trace.add('collector', 'ReplanRequested', {
      'fromPlanVersion': obligation.plan.planVersion,
      'reason': req.reason,
    });
    return [ReplanRequestedOutput(req)];
  }

  List<CollectorOutput> _evaluateTop() {
    if (_terminalEmitted || _stack.isEmpty) return const [];

    final outputs = <CollectorOutput>[];

    // Evaluate from top; pop resolved obligations.
    while (_stack.isNotEmpty && !_terminalEmitted) {
      final top = _stack.last;
      final contract = top.plan.completionContract;

      if (contract.overall == OverallDoneCriteria.explicitTerminalOnly) {
        // Subscriptions do not complete on EOSE/accounting; wait for explicit terminal.
        break;
      }

      final allAccounted = top.isEmptyPlan || top.allAccounted;

      if (!allAccounted) break;

      if (allAccounted && !top.hasNonComplete) {
        trace.add('collector', 'ObligationSatisfied', {
          'planVersion': top.plan.planVersion,
          'accounted':
              '${top.accountedCount}/${top.plan.expectedSubrequestCount}',
        });
        _stack.removeLast();
        // A completed follow-up obligation resolves the failure that caused it.
        final parent = _followedUpBy(top.plan);
        if (parent != null) {
          trace.add('collector', 'FollowUpResolvedNonComplete', {
            'parentPlanVersion': parent.plan.planVersion,
            'resolvedByPlanVersion': top.plan.planVersion,
          });
          parent.followUpEnded(top.plan.followUpTo?.subrequestIndex);
        }
        continue;
      }

      // Fully accounted but non-complete: keep the request open for a follow-up
      // plan from the routing policy. Only an explicit terminal decision may
      // close the user stream from here.
      trace.add('collector', 'ObligationPendingFollowUp', {
        'planVersion': top.plan.planVersion,
        'accounted':
            '${top.accountedCount}/${top.plan.expectedSubrequestCount}',
      });
      break;
    }

    if (_stack.isEmpty && !_terminalEmitted) {
      outputs.addAll(
        _terminalOutputs(const TerminalEvent(TerminalKind.completed)),
      );
    }
    return outputs;
  }

  List<CollectorOutput> _terminalOutputs(TerminalEvent terminal) {
    if (_terminalEmitted) return const [];
    _terminalEmitted = true;
    trace.add('collector', 'RequestTerminal', {
      'kind': terminal.kind.name,
      'message': terminal.message,
    });
    return [
      DirectiveOutput(TeardownDirective(request.requestId, terminal.kind.name)),
      TerminalOutput(terminal),
    ];
  }
}
