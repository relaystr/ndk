import 'execution_plan.dart';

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
