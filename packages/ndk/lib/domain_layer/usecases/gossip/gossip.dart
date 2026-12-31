import 'package:meta/meta.dart';
import 'package:ndk_core/domain_layer/entities/read_write_marker.dart';
import 'package:ndk_core/domain_layer/entities/relay_set.dart';
import 'package:ndk_core/domain_layer/usecases/broadcast_pipeline/broadcast_routing_policy.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/routing_policy.dart';

import 'broadcast_audience.dart';
import 'gossip_broadcast_routing_policy.dart';
import 'gossip_context.dart';
import 'gossip_request_routing_policy.dart';
import 'gossip_strategy.dart';

/// Routes by the relays users declare, also known as the outbox model.
///
/// Pass [requestRouting] to `NdkConfig.requestRoutingPolicy` to read what users
/// wrote from their outboxes and what mentions them from their inboxes. Pass
/// [broadcastRouting] to `NdkConfig.broadcastRoutingPolicy` to publish to the
/// outboxes of the author and to the inboxes of those an event is meant for.
/// Each works without the other, for the one `Ndk` they are configured in.
///
/// Relay lists come from the cache of that `Ndk`. Missing and outdated ones are
/// looked up on the discovery relays, without authenticating.
@experimental
class Gossip {
  /// How to route requests that name no relays.
  final RequestRoutingPolicy requestRouting;

  /// How to route broadcasts that name no relays.
  final BroadcastRoutingPolicy broadcastRouting;

  final GossipRequestRoutingPolicy Function(GossipStrategy strategy)
  _requestRoutingWith;

  Gossip._({
    required AttachableGossipContext context,
    required GossipStrategy strategy,
    required this._requestRoutingWith,
    required RecipientResolver? recipientsOf,
    required int maxRecipients,
    required int maxInboxRelays,
    required int maxBroadcastRelays,
    required Duration lookupTimeout,
    required bool useInferredRelays,
  }) : requestRouting = _requestRoutingWith(strategy),
       broadcastRouting = GossipBroadcastRoutingPolicy(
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
  /// [discoveryRelays] are asked for relay lists. Being one only makes a relay a
  /// destination of the relay lists of the user. It still receives other events
  /// when it is also a bootstrap relay, or an outbox or inbox somebody declared.
  /// Without any, only cached lists are used. \
  /// [strategy] picks the relays to read from, unless a request brings another
  /// policy such as [precomputed]. \
  /// [configuredRelays] maps public keys to relays that replace the ones the
  /// user declared. \
  /// [useContactLists] also reads relays from the content of kind 3 events, for
  /// users without a NIP-65 list. \
  /// [isAllowed] refuses relays, given their normalized url. Blocked and ignored
  /// relays of the `Ndk` are always refused. \
  /// [allowLocalRelays] permits relays on this device or in private networks that
  /// relay lists, hints or relay sets name. Otherwise anybody could make the
  /// application connect to them. Bootstrap, discovery and configured relays may
  /// always be local. \
  /// [recipientsOf] names who a public event is meant for. Null as a result
  /// leaves it to NDK, which knows notes, reactions, reposts and comments. \
  /// [maxRecipients] and [maxBroadcastRelays] limit one broadcast,
  /// [maxInboxRelays] the inboxes used of each recipient. \
  /// [maxRequestRelays] limits the relays of users one request reads from. \
  /// [lookupTimeout] is how long relay lists may be looked for before going
  /// ahead with the known ones. \
  /// [discoveryTimeout] is how long the discovery relays may answer: lists that
  /// arrive after [lookupTimeout] are kept for later requests. \
  /// [useInferredRelays] also publishes to relays that only tags suggest, for
  /// recipients without a relay list.
  factory Gossip({
    required Iterable<String> discoveryRelays,
    GossipStrategy strategy = const DynamicStrategy(),
    Map<String, Map<String, ReadWriteMarker>> configuredRelays = const {},
    bool useContactLists = false,
    bool Function(String relayUrl)? isAllowed,
    bool allowLocalRelays = false,
    RecipientResolver? recipientsOf,
    int maxRecipients = 50,
    int maxInboxRelays = 5,
    int maxBroadcastRelays = 50,
    int maxRequestRelays = 200,
    Duration lookupTimeout = const Duration(seconds: 4),
    Duration discoveryTimeout = const Duration(seconds: 10),
    bool useInferredRelays = false,
  }) {
    final context = AttachableGossipContext(
      discoveryRelays: discoveryRelays,
      configuredRelays: configuredRelays,
      useContactLists: useContactLists,
      lookupTimeout: lookupTimeout,
      discoveryTimeout: discoveryTimeout,
      isAllowed: isAllowed,
      allowLocalRelays: allowLocalRelays,
    );
    return Gossip._(
      context: context,
      strategy: strategy,
      requestRoutingWith: (strategy) => GossipRequestRoutingPolicy(
        context: context,
        strategy: strategy,
        maxRelays: maxRequestRelays,
        lookupTimeout: lookupTimeout,
      ),
      recipientsOf: recipientsOf,
      maxRecipients: maxRecipients,
      maxInboxRelays: maxInboxRelays,
      maxBroadcastRelays: maxBroadcastRelays,
      lookupTimeout: lookupTimeout,
      useInferredRelays: useInferredRelays,
    );
  }

  /// A policy for single requests that starts with the relays of [relaySet].
  ///
  /// Relays that fail are replaced, and users the set does not cover are looked
  /// up. Keep the policy to reuse it: requests only share relay subscriptions
  /// when they use the same one. The `Ndk` has to be configured with
  /// [requestRouting] or [broadcastRouting].
  RequestRoutingPolicy precomputed(RelaySet relaySet) =>
      _requestRoutingWith(PrecomputedStrategy.from(relaySet));
}
