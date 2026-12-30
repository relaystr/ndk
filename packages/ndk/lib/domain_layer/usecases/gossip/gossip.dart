import 'package:meta/meta.dart';
import 'package:ndk_core/domain_layer/entities/read_write_marker.dart';
import 'package:ndk_core/domain_layer/usecases/broadcast_pipeline/broadcast_routing_policy.dart';

import 'broadcast_audience.dart';
import 'gossip_broadcast_routing_policy.dart';
import 'gossip_context.dart';

/// Routes by the relays users declare, also known as the outbox model.
///
/// Pass [broadcastRouting] to `NdkConfig.broadcastRoutingPolicy` to publish to
/// the outboxes of the author and to the inboxes of those an event is meant
/// for. It works for the one `Ndk` it is configured in.
///
/// Relay lists come from the cache of that `Ndk`. Missing and outdated ones are
/// looked up on the discovery relays, without authenticating.
@experimental
class Gossip {
  /// How to route broadcasts that name no relays.
  final BroadcastRoutingPolicy broadcastRouting;

  Gossip._({
    required AttachableGossipContext context,
    required RecipientResolver? recipientsOf,
    required int maxRecipients,
    required int maxInboxRelays,
    required int maxBroadcastRelays,
    required Duration lookupTimeout,
    required bool useInferredRelays,
  }) : broadcastRouting = GossipBroadcastRoutingPolicy(
         context: context,
         audienceResolver: AudienceResolver(
           context: context,
           recipientsOf: recipientsOf,
           maxRecipients: maxRecipients,
         ),
         maxInboxRelays: maxInboxRelays,
         maxTargets: maxBroadcastRelays,
         lookupTimeout: lookupTimeout,
         useInferredRelays: useInferredRelays,
       );

  /// Creates the routing for one `Ndk`.
  ///
  /// [discoveryRelays] are asked for relay lists. They are not published to,
  /// except for the relay lists of the user. Without any, only cached lists are
  /// used. \
  /// [configuredRelays] maps public keys to relays that replace the ones the
  /// user declared. \
  /// [useContactLists] also reads relays from the content of kind 3 events, for
  /// users without a NIP-65 list. \
  /// [isAllowed] refuses relays, given their normalized url. Blocked and ignored
  /// relays of the `Ndk` are always refused. \
  /// [recipientsOf] names who a public event is meant for. Null as a result
  /// leaves it to NDK, which knows notes, reactions, reposts and comments. \
  /// [maxRecipients] and [maxBroadcastRelays] limit one broadcast,
  /// [maxInboxRelays] the inboxes used of each recipient. \
  /// [lookupTimeout] is how long relay lists may be looked for before going
  /// ahead with the known ones. \
  /// [useInferredRelays] also publishes to relays that only tags suggest, for
  /// recipients without a relay list.
  factory Gossip({
    required Iterable<String> discoveryRelays,
    Map<String, Map<String, ReadWriteMarker>> configuredRelays = const {},
    bool useContactLists = false,
    bool Function(String relayUrl)? isAllowed,
    RecipientResolver? recipientsOf,
    int maxRecipients = 50,
    int maxInboxRelays = 5,
    int maxBroadcastRelays = 50,
    Duration lookupTimeout = const Duration(seconds: 4),
    bool useInferredRelays = false,
  }) => Gossip._(
    context: AttachableGossipContext(
      discoveryRelays: discoveryRelays,
      configuredRelays: configuredRelays,
      useContactLists: useContactLists,
      lookupTimeout: lookupTimeout,
      isAllowed: isAllowed,
    ),
    recipientsOf: recipientsOf,
    maxRecipients: maxRecipients,
    maxInboxRelays: maxInboxRelays,
    maxBroadcastRelays: maxBroadcastRelays,
    lookupTimeout: lookupTimeout,
    useInferredRelays: useInferredRelays,
  );
}
