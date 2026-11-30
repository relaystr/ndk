import '../../entities/filter.dart';
import '../../entities/nip_01_event.dart';
import '../../entities/auth_policy.dart';
import '../../entities/relay_set.dart';

/// High-level request kind.
enum RequestKind { query, subscription }

/// Immutable normalized request input for the pipeline.
class RequestDescriptor {
  final String requestId;
  final String? name;
  final RequestKind kind;
  final List<Filter> filters;
  final Iterable<String>? explicitRelays;
  final Iterable<String>? hintedRelays;
  final RelaySet? relaySet;
  final bool cacheRead;
  final bool cacheWrite;
  final bool closeOnEOSE;
  final Duration? timeoutDuration;
  final int desiredCoverage;
  final AuthPolicy? auth;

  const RequestDescriptor({
    required this.requestId,
    required this.name,
    required this.kind,
    required this.filters,
    required this.explicitRelays,
    required this.hintedRelays,
    this.relaySet,
    required this.cacheRead,
    required this.cacheWrite,
    required this.closeOnEOSE,
    required this.timeoutDuration,
    required this.desiredCoverage,
    required this.auth,
  });

  bool get isSubscription => kind == RequestKind.subscription;
}

/// Provenance/source of an observed event.
class EventProvenance {
  final String source; // e.g. "cache" or relay url
  final String? planVersion;
  final int? subrequestIndex;
  final int? subrequestTotal;

  const EventProvenance({
    required this.source,
    this.planVersion,
    this.subrequestIndex,
    this.subrequestTotal,
  });
}

/// Event delivered towards dedup/user stream.
class DeliverableEvent {
  final Nip01Event event;
  final EventProvenance provenance;

  const DeliverableEvent({required this.event, required this.provenance});
}

enum HookType { onData, onEmpty, onErr }

/// Hook outcome classification for completion purposes (policy-defined meaning).
enum HookCompletionDisposition { complete, nonComplete }

/// Control-flow decision a hook/collector path may request.
enum HookControlDecision { continueExecution, replan, stop }

/// Result of evaluating/applying a hook for one observation.
class HookOutcome {
  final HookType hookType;
  final HookCompletionDisposition disposition;
  final HookControlDecision control;
  final String? reason;
  final Object? followUpContext;

  const HookOutcome({
    required this.hookType,
    required this.disposition,
    this.control = HookControlDecision.continueExecution,
    this.reason,
    this.followUpContext,
  });

  const HookOutcome.complete(
    this.hookType, {
    this.control = HookControlDecision.continueExecution,
    this.reason,
    this.followUpContext,
  }) : disposition = HookCompletionDisposition.complete;

  const HookOutcome.nonComplete(
    this.hookType, {
    this.control = HookControlDecision.replan,
    this.reason,
    this.followUpContext,
  }) : disposition = HookCompletionDisposition.nonComplete;
}

/// Declarative per-hook-type done policy: how an outcome disposition affects completion.
class HookDonePolicy {
  /// Dispositions that count as complete for this hook type.
  final Set<HookCompletionDisposition> completingDispositions;

  /// If true, a non-complete outcome requires follow-up work (stack-like obligation).
  final bool requireFollowUpOnNonComplete;

  const HookDonePolicy({
    this.completingDispositions = const {HookCompletionDisposition.complete},
    this.requireFollowUpOnNonComplete = true,
  });

  bool isDispositionComplete(HookCompletionDisposition disposition) =>
      completingDispositions.contains(disposition);

  const HookDonePolicy.alwaysComplete()
    : completingDispositions = const {
        HookCompletionDisposition.complete,
        HookCompletionDisposition.nonComplete,
      },
      requireFollowUpOnNonComplete = false;
}

/// Overall completion criteria for a plan scope.
enum OverallDoneCriteria {
  /// Complete when all indexed subrequests accounted for and no hook outcomes are non-complete (or follow-ups resolved).
  allAccountedAndNoPendingFollowUp,

  /// Subscription stays open until explicit terminal (cancel/stop/timeout/failure policy).
  explicitTerminalOnly,
}

/// Completion contract attached by routing policy to a plan.
class CompletionContract {
  final Map<HookType, HookDonePolicy> hookPolicies;
  final OverallDoneCriteria overall;

  const CompletionContract({
    required this.hookPolicies,
    required this.overall,
  });

  HookDonePolicy policyFor(HookType type) =>
      hookPolicies[type] ?? const HookDonePolicy();

  factory CompletionContract.queryDefault({int expectedSubrequests = 1}) {
    return const CompletionContract(
      hookPolicies: {
        HookType.onData: HookDonePolicy.alwaysComplete(),
        HookType.onEmpty: HookDonePolicy.alwaysComplete(),
        // by default errors are non-complete and require follow-up/replan
        HookType.onErr: HookDonePolicy(
          completingDispositions: {HookCompletionDisposition.complete},
          requireFollowUpOnNonComplete: true,
        ),
      },
      overall: OverallDoneCriteria.allAccountedAndNoPendingFollowUp,
    );
  }

  factory CompletionContract.subscriptionDefault() {
    return const CompletionContract(
      hookPolicies: {
        HookType.onData: HookDonePolicy.alwaysComplete(),
        HookType.onEmpty: HookDonePolicy.alwaysComplete(),
        HookType.onErr: HookDonePolicy(
          completingDispositions: {HookCompletionDisposition.complete},
          requireFollowUpOnNonComplete: true,
        ),
      },
      overall: OverallDoneCriteria.explicitTerminalOnly,
    );
  }
}

/// A single subrequest within a plan (1..N).
class PlannedSubrequest {
  /// 1-based index
  final int index;

  /// total in plan
  final int total;
  final String targetRelay;
  final List<Filter> filters;

  const PlannedSubrequest({
    required this.index,
    required this.total,
    required this.targetRelay,
    required this.filters,
  });

  String get label => '$index of $total';
}

/// Execution plan produced by routing policy.
class ExecutionPlan {
  final String planVersion;
  final String requestId;
  final List<PlannedSubrequest> subrequests;
  final CompletionContract completionContract;

  /// Optional reason/metadata (e.g. follow-up for obligation).
  final String? reason;

  const ExecutionPlan({
    required this.planVersion,
    required this.requestId,
    required this.subrequests,
    required this.completionContract,
    this.reason,
  });

  int get expectedSubrequestCount => subrequests.length;
}

/// Cache lookup summary sent to routing policy.
class CacheLookupResult {
  final List<Nip01Event> hits;
  final bool satisfiedByCache;

  const CacheLookupResult({
    required this.hits,
    this.satisfiedByCache = false,
  });

  int get hitCount => hits.length;
  bool get hasHits => hits.isNotEmpty;
}

/// Kinds of results coming from coordinator, correlated to plan/subrequest.
enum CoordinatorResultKind {
  dispatched,
  event,
  eose,
  closed,
  notice,
  error,
  timeout,
  auth,
  notSent,
}

/// Indexed execution result from coordinator/relay pool.
class CoordinatorResult {
  final String requestId;
  final String planVersion;
  final int subrequestIndex; // 1-based
  final int subrequestTotal;
  final String relayUrl;
  final CoordinatorResultKind kind;
  final Nip01Event? event;
  final String? message;
  final Object? error;

  const CoordinatorResult({
    required this.requestId,
    required this.planVersion,
    required this.subrequestIndex,
    required this.subrequestTotal,
    required this.relayUrl,
    required this.kind,
    this.event,
    this.message,
    this.error,
  });
}

/// Terminal outcome emitted by collector (single source of truth).
enum TerminalKind { completed, cancelled, failed, timedOut }

class TerminalEvent {
  final TerminalKind kind;
  final String? message;
  final Object? error;

  const TerminalEvent(this.kind, {this.message, this.error});
}

/// Request for routing policy to produce a follow-up plan.
class ReplanRequest {
  final String requestId;
  final String? fromPlanVersion;
  final String reason;
  final Object? context;

  const ReplanRequest({
    required this.requestId,
    this.fromPlanVersion,
    required this.reason,
    this.context,
  });
}

/// Directive from collector to coordinator.
sealed class CoordinatorDirective {
  const CoordinatorDirective();
}

class TeardownDirective extends CoordinatorDirective {
  final String requestId;
  final String reason;
  const TeardownDirective(this.requestId, this.reason);
}

class ApplyPlanDirective extends CoordinatorDirective {
  final ExecutionPlan plan;
  const ApplyPlanDirective(this.plan);
}

/// Input to the routing policy stream.
///
/// A single policy stream receives both the initial planning request and any
/// follow-up requests emitted by the collector. This keeps routing reactive and
/// allows a policy to emit several plans (or no plan) per trigger.
sealed class PlanningInput {
  const PlanningInput();

  RequestDescriptor get request;
  RequestTrace get trace;
}

class InitialPlanningInput extends PlanningInput {
  @override
  final RequestDescriptor request;
  final CacheLookupResult cache;

  @override
  final RequestTrace trace;

  const InitialPlanningInput({
    required this.request,
    required this.cache,
    required this.trace,
  });
}

class ReplanPlanningInput extends PlanningInput {
  @override
  final RequestDescriptor request;
  final ReplanRequest replan;

  @override
  final RequestTrace trace;

  const ReplanPlanningInput({
    required this.request,
    required this.replan,
    required this.trace,
  });
}

/// Output from the routing policy stream.
sealed class PlanningOutput {
  const PlanningOutput();
}

class PlanProduced extends PlanningOutput {
  final ExecutionPlan plan;

  const PlanProduced(this.plan);
}

/// Explicit signal that a replan trigger did not produce a plan. The collector
/// keeps the obligation pending; the pipeline only records the trace.
class PlanNotProduced extends PlanningOutput {
  final ReplanRequest request;

  const PlanNotProduced(this.request);
}

/// Input to the collector's stream-oriented state machine.
sealed class CollectorInput {
  const CollectorInput();
}

class AddPlanInput extends CollectorInput {
  final ExecutionPlan plan;

  const AddPlanInput(this.plan);
}

class CoordinatorResultInput extends CollectorInput {
  final CoordinatorResult result;

  const CoordinatorResultInput(this.result);
}

class CancelInput extends CollectorInput {
  final String reason;

  const CancelInput(this.reason);
}

class TimeoutInput extends CollectorInput {
  final String reason;

  const TimeoutInput(this.reason);
}

/// Output from the collector's stream-oriented state machine.
sealed class CollectorOutput {
  const CollectorOutput();
}

class DeliverOutput extends CollectorOutput {
  final DeliverableEvent event;

  const DeliverOutput(this.event);
}

class DirectiveOutput extends CollectorOutput {
  final CoordinatorDirective directive;

  const DirectiveOutput(this.directive);
}

class ReplanRequestedOutput extends CollectorOutput {
  final ReplanRequest request;

  const ReplanRequestedOutput(this.request);
}

class TerminalOutput extends CollectorOutput {
  final TerminalEvent terminal;

  const TerminalOutput(this.terminal);
}

/// Stream events emitted by the cache stage.
sealed class CacheStageEvent {
  const CacheStageEvent();
}

class CacheHitEvent extends CacheStageEvent {
  final Nip01Event event;
  final EventProvenance provenance;

  const CacheHitEvent({required this.event, required this.provenance});
}

class CacheLookupCompletedEvent extends CacheStageEvent {
  final CacheLookupResult result;

  const CacheLookupCompletedEvent(this.result);
}

/// Immutable trace entry (append-only observability).
class TraceEntry {
  final DateTime at;
  final String stage;
  final String type;
  final Map<String, Object?> data;

  TraceEntry({
    DateTime? at,
    required this.stage,
    required this.type,
    this.data = const {},
  }) : at = at ?? DateTime.now();

  @override
  String toString() => 'TraceEntry($stage.$type $data)';
}

/// Append-only trace log.
class RequestTrace {
  final List<TraceEntry> _entries = <TraceEntry>[];
  List<TraceEntry> get entries => List.unmodifiable(_entries);

  void add(String stage, String type, [Map<String, Object?> data = const {}]) {
    _entries.add(TraceEntry(stage: stage, type: type, data: data));
  }
}
