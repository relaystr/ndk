import '../nip_01_event.dart';
import '../relay_publish_outcome.dart';
import 'broadcast_plan.dart';

/// A relay of a broadcast and what became of the event there.
class BroadcastTargetDelivery {
  /// the relay, and why it was chosen
  final BroadcastTarget target;

  /// what became of the event, null while that is open
  final RelayPublishOutcome? outcome;

  /// creates a new [BroadcastTargetDelivery]
  const BroadcastTargetDelivery(this.target, [this.outcome]);

  /// whether the relay confirmed it has the event
  bool get isAccepted => outcome?.isAccepted ?? false;

  /// whether the relay may still confirm it
  bool get isPending => outcome == null;

  @override
  String toString() => '$target: ${outcome ?? 'pending'}';
}

/// How many of the relays that serve one purpose have an event.
class BroadcastCoverage {
  /// relays the event was sent to for this purpose
  final int targets;

  /// how many of them confirmed they have it
  final int accepted;

  /// how many of them may still confirm it
  final int pending;

  /// creates a new [BroadcastCoverage]
  const BroadcastCoverage({
    required this.targets,
    required this.accepted,
    required this.pending,
  });

  /// counts [deliveries]
  factory BroadcastCoverage.of(Iterable<BroadcastTargetDelivery> deliveries) {
    final all = deliveries.toList();
    return BroadcastCoverage(
      targets: all.length,
      accepted: all.where((delivery) => delivery.isAccepted).length,
      pending: all.where((delivery) => delivery.isPending).length,
    );
  }

  /// whether at least one relay has the event
  bool get isReached => accepted > 0;

  @override
  String toString() => '$accepted of $targets accepted, $pending pending';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BroadcastCoverage &&
          runtimeType == other.runtimeType &&
          targets == other.targets &&
          accepted == other.accepted &&
          pending == other.pending;

  @override
  int get hashCode => Object.hash(targets, accepted, pending);
}

/// Where the event of one broadcast went, by relay and by whom it is meant for.
///
/// It tells which relays have the event. Whether anybody saw it there remains
/// unknown.
class BroadcastDelivery {
  /// the event as sent, null when only its outcomes are known
  final Nip01Event? event;

  /// who chose the relays
  final BroadcastPlanOrigin origin;

  /// every relay the event is sent to
  final List<BroadcastTargetDelivery> targets;

  /// relays that were candidates but are not sent to
  final List<SkippedBroadcastTarget> skipped;

  /// pubkeys the event is meant for whose inboxes are unknown
  final Set<String> unresolvedRecipients;

  /// pubkeys the event is meant for that were left out because of a limit
  final Set<String> leftOutRecipients;

  /// ids of referenced events whose author is unknown
  final Set<String> unresolvedReferences;

  /// whether nothing changes any more
  final bool isFinal;

  /// creates a new [BroadcastDelivery]
  BroadcastDelivery({
    this.event,
    required this.origin,
    required Iterable<BroadcastTargetDelivery> targets,
    Iterable<SkippedBroadcastTarget> skipped = const [],
    Iterable<String> unresolvedRecipients = const [],
    Iterable<String> leftOutRecipients = const [],
    Iterable<String> unresolvedReferences = const [],
    required this.isFinal,
  }) : targets = List.unmodifiable(targets),
       skipped = List.unmodifiable(skipped),
       unresolvedRecipients = Set.unmodifiable(unresolvedRecipients),
       leftOutRecipients = Set.unmodifiable(leftOutRecipients),
       unresolvedReferences = Set.unmodifiable(unresolvedReferences);

  /// How the event was published on behalf of its author: on the relays the
  /// caller named, the configured ones or the outboxes.
  BroadcastCoverage get publication => _coverageFor(
    (reason) => switch (reason.role) {
      BroadcastTargetRole.explicit ||
      BroadcastTargetRole.configured ||
      BroadcastTargetRole.outbox => true,
      BroadcastTargetRole.inbox || BroadcastTargetRole.inferredInbox => false,
    },
  );

  /// How the event was delivered to the inboxes each recipient declared. Those
  /// without a target are part of it, with no relays.
  Map<String, BroadcastCoverage> get recipients => {
    for (final pubkey in {
      for (final delivery in targets)
        for (final reason in delivery.target.reasons)
          if (reason.role == BroadcastTargetRole.inbox) ?reason.pubkey,
      ...unresolvedRecipients,
      ...leftOutRecipients,
    })
      pubkey: _coverageFor(
        (reason) =>
            reason.role == BroadcastTargetRole.inbox && reason.pubkey == pubkey,
      ),
  };

  BroadcastCoverage _coverageFor(
    bool Function(BroadcastTargetReason reason) isMeant,
  ) => BroadcastCoverage.of(
    targets.where((delivery) => delivery.target.reasons.any(isMeant)),
  );
}
