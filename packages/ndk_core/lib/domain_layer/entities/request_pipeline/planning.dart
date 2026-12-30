import 'cache_lookup_result.dart';
import 'execution_plan.dart';
import 'replan_request.dart';
import 'request_descriptor.dart';
import 'request_trace.dart';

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

  /// The replan request this plan answers, null for the initial plan. A
  /// follow-up plan must set it: its completion resolves that request only.
  final ReplanRequest? replan;

  const PlanProduced(this.plan, {this.replan});
}

/// Explicit signal that a replan trigger did not produce a plan. The collector
/// stops waiting for a follow-up to that request.
class PlanNotProduced extends PlanningOutput {
  final ReplanRequest request;

  const PlanNotProduced(this.request);
}
