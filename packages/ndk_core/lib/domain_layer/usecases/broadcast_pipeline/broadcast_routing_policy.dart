import '../../entities/broadcast_pipeline/broadcast_pipeline_entities.dart';

/// Chooses the relays an event is published to.
///
/// One broadcast owns one [route] stream. It receives an
/// [InitialBroadcastPlanningInput], then one [FollowUpBroadcastPlanningInput]
/// per failed target. Each input is answered with a [BroadcastPlanProduced], or
/// for a follow-up with a [BroadcastPlanNotProduced] when there is nothing to
/// add. A policy may await routing data before it answers.
///
/// A policy only chooses destinations: it cannot end a broadcast, mark a target
/// as delivered, or go beyond [BroadcastDescriptor.explicitRelays].
abstract interface class BroadcastRoutingPolicy {
  /// Answers the planning [inputs] of one broadcast.
  Stream<BroadcastPlanningOutput> route(Stream<BroadcastPlanningInput> inputs);
}

/// Publishes to the relays the caller named, or to the configured ones.
///
/// It never looks up relay lists and never replaces a failed target. An empty
/// or wholly invalid list of explicit relays gives a plan without targets
/// instead of falling back to the configured relays.
class DirectBroadcastRoutingPolicy implements BroadcastRoutingPolicy {
  /// where to publish when the caller names no relay
  final List<String> defaultRelays;

  int _versionSeq = 0;

  /// creates a new [DirectBroadcastRoutingPolicy]
  DirectBroadcastRoutingPolicy({required Iterable<String> defaultRelays})
    : defaultRelays = List.unmodifiable(defaultRelays);

  @override
  Stream<BroadcastPlanningOutput> route(
    Stream<BroadcastPlanningInput> inputs,
  ) => inputs.map(
    (input) => switch (input) {
      InitialBroadcastPlanningInput() => BroadcastPlanProduced(_plan(input)),
      FollowUpBroadcastPlanningInput() => _noFollowUp(input),
    },
  );

  BroadcastPlan _plan(InitialBroadcastPlanningInput input) {
    final explicit = input.broadcast.explicitRelays;
    final (relays, origin, role) = explicit != null
        ? (explicit, BroadcastPlanOrigin.explicit, BroadcastTargetRole.explicit)
        : (
            defaultRelays,
            BroadcastPlanOrigin.configured,
            BroadcastTargetRole.configured,
          );

    final plan = BroadcastPlan(
      broadcastId: input.broadcast.broadcastId,
      planVersion: '${input.broadcast.broadcastId}:v${++_versionSeq}:initial',
      origin: origin,
      targets: [
        for (final url in relays)
          BroadcastTarget(
            relayUrl: url,
            reasons: [BroadcastTargetReason(role)],
          ),
      ],
    );
    input.trace.add('routing', 'BroadcastPlanned', {
      'planVersion': plan.planVersion,
      'origin': origin.name,
      'targets': plan.targets.keys.toList(),
      'skipped': plan.skipped.length,
    });
    return plan;
  }

  BroadcastPlanNotProduced _noFollowUp(FollowUpBroadcastPlanningInput input) {
    input.trace.add('routing', 'BroadcastFollowUpNoPlan', {
      'fromPlanVersion': input.fromPlanVersion,
      'relay': input.failedTarget.relayUrl,
      'outcome': input.outcome.status.name,
    });
    return BroadcastPlanNotProduced(input);
  }
}
