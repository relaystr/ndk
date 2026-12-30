import '../../../shared/helpers/relay_helper.dart';

/// Who chose the destinations of a [BroadcastPlan].
enum BroadcastPlanOrigin {
  /// the caller named the relays
  explicit,

  /// the configured publish relays
  configured,

  /// relay lists of the author and the recipients
  gossip,
}

/// Why a relay is a destination.
enum BroadcastTargetRole {
  /// the caller named it
  explicit,

  /// it is a configured publish relay
  configured,

  /// the author writes there
  outbox,

  /// a recipient reads there
  inbox,

  /// A recipient may read there, but never declared it. This does not count as
  /// delivery to an inbox.
  inferredInbox,
}

/// One reason to send to a relay, with the pubkey it serves if there is one.
class BroadcastTargetReason {
  /// what the relay is used for
  final BroadcastTargetRole role;

  /// the author of an outbox or the recipient of an inbox
  final String? pubkey;

  /// creates a new [BroadcastTargetReason]
  const BroadcastTargetReason(this.role, {this.pubkey});

  @override
  String toString() => pubkey == null ? role.name : '${role.name}($pubkey)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BroadcastTargetReason &&
          runtimeType == other.runtimeType &&
          role == other.role &&
          pubkey == other.pubkey;

  @override
  int get hashCode => Object.hash(role, pubkey);
}

/// A relay an event is sent to once, and every reason to send it there.
class BroadcastTarget {
  /// relay url, normalized once the target is part of a [BroadcastPlan]
  final String relayUrl;

  /// why the relay was chosen
  final Set<BroadcastTargetReason> reasons;

  /// creates a new [BroadcastTarget]
  BroadcastTarget({
    required this.relayUrl,
    required Iterable<BroadcastTargetReason> reasons,
  }) : reasons = Set.unmodifiable(reasons);

  @override
  String toString() => '$relayUrl ${reasons.join(', ')}';
}

/// Why a candidate relay is not a destination.
enum BroadcastSkipReason {
  /// the url is not a relay url
  invalidUrl,

  /// the relay is blocked or ruled out by a restriction of the broadcast
  notPermitted,

  /// the plan already has as many destinations as it may have
  overLimit,
}

/// A candidate relay the plan leaves out.
class SkippedBroadcastTarget {
  /// the url as the candidate gave it
  final String relayUrl;

  /// why it was left out
  final BroadcastSkipReason reason;

  /// creates a new [SkippedBroadcastTarget]
  const SkippedBroadcastTarget(this.relayUrl, this.reason);

  @override
  String toString() => '$relayUrl ${reason.name}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SkippedBroadcastTarget &&
          runtimeType == other.runtimeType &&
          relayUrl == other.relayUrl &&
          reason == other.reason;

  @override
  int get hashCode => Object.hash(relayUrl, reason);
}

/// Where to send one event, produced by a routing policy.
///
/// Routing metadata stays local, none of it is sent to relays.
class BroadcastPlan {
  /// the broadcast this plan belongs to
  final String broadcastId;

  /// identifies this plan among the plans of its broadcast
  final String planVersion;

  /// who chose the destinations
  final BroadcastPlanOrigin origin;

  /// destinations by normalized relay url
  final Map<String, BroadcastTarget> targets;

  /// candidates that were left out
  final List<SkippedBroadcastTarget> skipped;

  /// pubkeys the event is meant for whose relays are unknown
  final Set<String> unresolvedRecipients;

  /// pubkeys the event is meant for that no target serves because of a limit
  final Set<String> leftOutRecipients;

  /// Ids of events this one refers to whose author is unknown. They may have
  /// authors the event is meant for.
  final Set<String> unresolvedReferences;

  const BroadcastPlan._({
    required this.broadcastId,
    required this.planVersion,
    required this.origin,
    required this.targets,
    required this.skipped,
    required this.unresolvedRecipients,
    required this.leftOutRecipients,
    required this.unresolvedReferences,
  });

  /// Creates a plan with one target per relay.
  ///
  /// Urls are normalized, targets of the same relay are merged into one that
  /// keeps every reason, and invalid urls end up in [skipped].
  factory BroadcastPlan({
    required String broadcastId,
    required String planVersion,
    required BroadcastPlanOrigin origin,
    required Iterable<BroadcastTarget> targets,
    Iterable<SkippedBroadcastTarget> skipped = const [],
    Iterable<String> unresolvedRecipients = const [],
    Iterable<String> leftOutRecipients = const [],
    Iterable<String> unresolvedReferences = const [],
  }) {
    final byUrl = <String, BroadcastTarget>{};
    final leftOut = {...skipped};
    for (final target in targets) {
      final url = cleanRelayUrl(target.relayUrl);
      if (url == null) {
        leftOut.add(
          SkippedBroadcastTarget(
            target.relayUrl,
            BroadcastSkipReason.invalidUrl,
          ),
        );
        continue;
      }
      byUrl[url] = BroadcastTarget(
        relayUrl: url,
        reasons: {...?byUrl[url]?.reasons, ...target.reasons},
      );
    }
    return BroadcastPlan._(
      broadcastId: broadcastId,
      planVersion: planVersion,
      origin: origin,
      targets: Map.unmodifiable(byUrl),
      skipped: List.unmodifiable(leftOut),
      unresolvedRecipients: Set.unmodifiable(unresolvedRecipients),
      leftOutRecipients: Set.unmodifiable(leftOutRecipients),
      unresolvedReferences: Set.unmodifiable(unresolvedReferences),
    );
  }
}
