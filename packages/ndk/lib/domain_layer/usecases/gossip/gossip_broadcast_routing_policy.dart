import 'dart:math';

import 'package:ndk_core/domain_layer/entities/broadcast_pipeline/broadcast_pipeline_entities.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/read_write.dart';
import 'package:ndk_core/domain_layer/usecases/broadcast_pipeline/broadcast_routing_policy.dart';

import '../../entities/nip_65.dart';
import 'broadcast_audience.dart';
import 'gossip_context.dart';
import 'relay_associations.dart';
import 'relay_list_events.dart';
import 'relay_ranking.dart';
import 'routing_stream.dart';

/// Publishes to the outboxes of the author and the inboxes of the recipients.
///
/// Relays named by the caller are used as they are. Private events, ephemeral
/// ones and those of relay-based groups go to the fallback relays, as they do
/// without gossip. When an inbox fails, the next one the recipient declared is
/// tried.
class GossipBroadcastRoutingPolicy implements BroadcastRoutingPolicy {
  /// where relays and referenced events are looked up
  final GossipContext context;

  final AudienceResolver _audience;

  /// how many inboxes of each recipient are written to
  final int maxInboxRelays;

  /// how many relays one broadcast may send to, replacements included
  final int maxTargets;

  /// how long to look for relays before settling for the known ones
  final Duration lookupTimeout;

  /// whether to also try relays that only hints suggest, for recipients
  /// without a relay list
  final bool useInferredRelays;

  /// Creates the policy.
  GossipBroadcastRoutingPolicy({
    required this.context,
    required AudienceResolver audienceResolver,
    this.maxInboxRelays = 5,
    this.maxTargets = 50,
    this.lookupTimeout = const Duration(seconds: 4),
    this.useInferredRelays = false,
  }) : _audience = audienceResolver;

  @override
  Stream<BroadcastPlanningOutput> route(Stream<BroadcastPlanningInput> inputs) {
    final routing = _BroadcastRouting(this);
    return answerEach(
      inputs,
      (input, cancelled) => switch (input) {
        InitialBroadcastPlanningInput() => routing.plan(input, cancelled),
        FollowUpBroadcastPlanningInput() => routing.replace(input),
      },
    );
  }
}

class _BroadcastRouting {
  final GossipBroadcastRoutingPolicy _policy;
  final Map<String, List<String>> _inboxes = {};
  final Set<String> _planned = {};
  int _version = 0;

  _BroadcastRouting(this._policy);

  GossipContext get _context => _policy.context;

  Future<BroadcastPlanningOutput> plan(
    InitialBroadcastPlanningInput input,
    Future<void> cancelled,
  ) async {
    final broadcast = input.broadcast;
    final gossiped = broadcast.explicitRelays != null
        ? null
        : await withinLimit(
            lookupLimit(_policy.lookupTimeout, broadcast.timeout),
            cancelled,
            (ended) => _gossip(broadcast, ended),
          );
    if (gossiped == null) {
      return DirectBroadcastRoutingPolicy(
        defaultRelays: _context.fallbackRelays,
      ).route(Stream.value(input)).first;
    }
    _planned.addAll(gossiped.targets.keys);
    input.trace.add('routing', 'GossipBroadcastPlanned', {
      'planVersion': gossiped.planVersion,
      'targets': gossiped.targets.keys.toList(),
      'unresolvedRecipients': gossiped.unresolvedRecipients.length,
      'leftOutRecipients': gossiped.leftOutRecipients.length,
      'unresolvedReferences': gossiped.unresolvedReferences.length,
    });
    return BroadcastPlanProduced(gossiped);
  }

  Future<BroadcastPlan?> _gossip(
    BroadcastDescriptor broadcast,
    Future<void> ended,
  ) async {
    final event = broadcast.event;
    final audience = await _policy._audience.resolve(
      event,
      relatedEvents: broadcast.relatedEvents,
      ended: ended,
    );
    if (audience == null) return null;

    final (outboxes, inboxes) = await (
      _context.directory.resolve(
        {event.pubKey},
        direction: RelayDirection.outbox,
        cancelled: ended,
      ),
      _context.directory.resolve(
        audience.recipients.toSet(),
        direction: RelayDirection.inbox,
        hints: _policy.useInferredRelays ? audience.hints : const [],
        cancelled: ended,
      ),
    ).wait;

    _inboxes.addAll({
      for (final recipient in audience.recipients)
        if (inboxes.byPubkey[recipient] case final relays?
            when relays.status == RelayListStatus.found)
          recipient: relays.declaredUrls.toList(),
    });
    return _assemble(
      broadcast,
      audience: audience,
      authorTargets: _authorTargets(event, outboxes.byPubkey[event.pubKey]),
      inferred: {
        for (final recipient in audience.recipients)
          if (!_inboxes.containsKey(recipient))
            for (final relay
                in inboxes.byPubkey[recipient]?.inferred ??
                    const <RelayAssociation>[])
              (recipient, relay.relayUrl),
      },
    );
  }

  /// The relays the author publishes to, with the reason for each. A relay list
  /// also goes to the relays it names and to those that collect relay lists.
  Map<String, BroadcastTargetReason> _authorTargets(
    Nip01Event event,
    PubkeyRelays? known,
  ) {
    final outbox = BroadcastTargetReason(
      BroadcastTargetRole.outbox,
      pubkey: event.pubKey,
    );
    const configured = BroadcastTargetReason(BroadcastTargetRole.configured);
    final isRelayList = event.kind == Nip65.kKind;
    final declared = {
      if (isRelayList) ..._writeRelaysNamedIn(event),
      ...?known?.declaredUrls,
    };
    return {
      if (declared.isEmpty)
        for (final url in _context.fallbackRelays) url: configured,
      if (isRelayList)
        for (final url in _context.discoveryRelays) url: configured,
      for (final url in declared) url: outbox,
    };
  }

  Iterable<String> _writeRelaysNamedIn(Nip01Event relayList) {
    final relays = (RelayListEvents()..add(relayList))
        .content(contactLists: false)
        ?.relays;
    return [
      for (final MapEntry(key: url, value: marker)
          in relays?.entries ?? const <MapEntry<String, Never>>[])
        if (marker.isWrite) ?usableRelayUrl(url),
    ].where(_context.isAllowed);
  }

  BroadcastPlan _assemble(
    BroadcastDescriptor broadcast, {
    required BroadcastAudience audience,
    required Map<String, BroadcastTargetReason> authorTargets,
    required Set<(String, String)> inferred,
  }) {
    final maxTargets = _policy.maxTargets;
    final destinations = selectDestinations(
      _inboxes,
      maxPerPubkey: _policy.maxInboxRelays,
      maxTargets: maxTargets,
      health: _context.relayHealth,
      chosen: authorTargets.keys.take(maxTargets).toSet(),
    );
    final targets = {
      for (final MapEntry(key: url, value: recipients)
          in destinations.targets.entries)
        url: [
          ?authorTargets[url],
          for (final recipient in recipients)
            BroadcastTargetReason(BroadcastTargetRole.inbox, pubkey: recipient),
        ],
    };
    for (final (recipient, url) in inferred) {
      if (!targets.containsKey(url) && targets.length >= maxTargets) continue;
      targets
          .putIfAbsent(url, () => [])
          .add(
            BroadcastTargetReason(
              BroadcastTargetRole.inferredInbox,
              pubkey: recipient,
            ),
          );
    }
    return _planOf(
      broadcast,
      targets,
      suffix: 'initial',
      skipped: {
        ...authorTargets.keys,
        for (final urls in _inboxes.values) ...urls,
      }.difference(targets.keys.toSet()),
      unresolvedRecipients: audience.recipients.where(
        (recipient) => !_inboxes.containsKey(recipient),
      ),
      leftOutRecipients: {...audience.leftOut, ...destinations.unreached},
      unresolvedReferences: audience.unresolvedReferences,
    );
  }

  Future<BroadcastPlanningOutput> replace(
    FollowUpBroadcastPlanningInput input,
  ) async {
    final recipients = {
      for (final reason in input.failedTarget.reasons)
        if (reason.role == BroadcastTargetRole.inbox) ?reason.pubkey,
    };
    final tried = {..._planned, ...input.attemptedRelays};
    final replacements = selectDestinations(
      {
        for (final recipient in recipients)
          recipient: _inboxes[recipient] ?? const [],
      },
      maxPerPubkey: 1,
      maxTargets: max(0, _policy.maxTargets - tried.length),
      health: _context.relayHealth,
      exclude: tried,
    ).targets;
    input.trace.add('routing', 'GossipBroadcastFollowUp', {
      'fromPlanVersion': input.fromPlanVersion,
      'relay': input.failedTarget.relayUrl,
      'outcome': input.outcome.status.name,
      'targets': replacements.keys.toList(),
    });
    if (replacements.isEmpty) return BroadcastPlanNotProduced(input);

    _planned.addAll(replacements.keys);
    return BroadcastPlanProduced(
      _planOf(input.broadcast, {
        for (final url in replacements.keys)
          url: [
            for (final MapEntry(key: pubkey, value: urls) in _inboxes.entries)
              if (urls.contains(url))
                BroadcastTargetReason(
                  BroadcastTargetRole.inbox,
                  pubkey: pubkey,
                ),
          ],
      }, suffix: 'followup'),
    );
  }

  BroadcastPlan _planOf(
    BroadcastDescriptor broadcast,
    Map<String, List<BroadcastTargetReason>> targets, {
    required String suffix,
    Iterable<String> skipped = const [],
    Iterable<String> unresolvedRecipients = const [],
    Iterable<String> leftOutRecipients = const [],
    Iterable<String> unresolvedReferences = const [],
  }) => BroadcastPlan(
    broadcastId: broadcast.broadcastId,
    planVersion: '${broadcast.broadcastId}:v${++_version}:$suffix',
    origin: BroadcastPlanOrigin.gossip,
    targets: [
      for (final MapEntry(key: url, value: reasons) in targets.entries)
        BroadcastTarget(relayUrl: url, reasons: reasons),
    ],
    skipped: [
      for (final url in skipped)
        SkippedBroadcastTarget(url, BroadcastSkipReason.overLimit),
    ],
    unresolvedRecipients: unresolvedRecipients,
    leftOutRecipients: leftOutRecipients,
    unresolvedReferences: unresolvedReferences,
  );
}
