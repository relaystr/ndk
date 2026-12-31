import '../filter.dart';
import 'completion_contract.dart';
import 'replan_request.dart';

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

  /// The replan request this plan answers. Once the plan is done, the
  /// subrequest it was about no longer keeps the request open. Without it, a
  /// follow-up plan stands for every failed subrequest of the plan before it.
  final ReplanRequest? followUpTo;

  const ExecutionPlan({
    required this.planVersion,
    required this.requestId,
    required this.subrequests,
    required this.completionContract,
    this.reason,
    this.followUpTo,
  });

  int get expectedSubrequestCount => subrequests.length;
}
