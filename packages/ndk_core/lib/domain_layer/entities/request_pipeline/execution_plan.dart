import '../filter.dart';
import 'completion_contract.dart';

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
