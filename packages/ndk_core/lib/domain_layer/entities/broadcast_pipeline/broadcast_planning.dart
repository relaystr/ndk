import '../relay_publish_outcome.dart';
import '../request_pipeline/request_trace.dart';
import 'broadcast_descriptor.dart';
import 'broadcast_plan.dart';

/// Input of a broadcast routing policy.
sealed class BroadcastPlanningInput {
  const BroadcastPlanningInput();

  /// the broadcast to plan for
  BroadcastDescriptor get broadcast;

  /// where the policy records its decisions
  RequestTrace get trace;
}

/// Asks for the first plan of a broadcast.
class InitialBroadcastPlanningInput extends BroadcastPlanningInput {
  @override
  final BroadcastDescriptor broadcast;

  @override
  final RequestTrace trace;

  /// creates a new [InitialBroadcastPlanningInput]
  const InitialBroadcastPlanningInput({
    required this.broadcast,
    required this.trace,
  });
}

/// Reports a failed target, which the policy may replace with other relays.
class FollowUpBroadcastPlanningInput extends BroadcastPlanningInput {
  @override
  final BroadcastDescriptor broadcast;

  @override
  final RequestTrace trace;

  /// version of the plan [failedTarget] belongs to
  final String fromPlanVersion;

  /// the target that failed
  final BroadcastTarget failedTarget;

  /// how it failed
  final RelayPublishOutcome outcome;

  /// normalized urls of every relay this broadcast has tried or is trying
  final Set<String> attemptedRelays;

  /// creates a new [FollowUpBroadcastPlanningInput]
  FollowUpBroadcastPlanningInput({
    required this.broadcast,
    required this.trace,
    required this.fromPlanVersion,
    required this.failedTarget,
    required this.outcome,
    required Iterable<String> attemptedRelays,
  }) : attemptedRelays = Set.unmodifiable(attemptedRelays);
}

/// Output of a broadcast routing policy.
sealed class BroadcastPlanningOutput {
  const BroadcastPlanningOutput();
}

/// A plan to run. After a follow-up it holds the additional targets only.
class BroadcastPlanProduced extends BroadcastPlanningOutput {
  /// the plan to run
  final BroadcastPlan plan;

  /// creates a new [BroadcastPlanProduced]
  const BroadcastPlanProduced(this.plan);
}

/// The policy has no other relay to offer for a failed target.
class BroadcastPlanNotProduced extends BroadcastPlanningOutput {
  /// the follow-up this answers
  final FollowUpBroadcastPlanningInput followUp;

  /// creates a new [BroadcastPlanNotProduced]
  const BroadcastPlanNotProduced(this.followUp);
}
