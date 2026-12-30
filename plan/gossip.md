# Optional gossip routing

**Status** — Implemented as an opt-in module in [#1052](https://github.com/relaystr/ndk/pull/1052), which is
open, on top of the merged directory from
[#1033](https://github.com/relaystr/ndk/pull/1033). See
[remaining work](#remaining-work) for what it leaves out. The API is experimental.

The goal follows [Mike Dilger's gossip model](https://mikedilger.com/gossip-model/).
People who share no relays should still be able to find each other's public
posts and replies. The same directory can answer both read and write questions.

| Intent | Relays to select |
| --- | --- |
| Read Bob's posts | Bob's outboxes |
| Read Bob's mentions | Bob's inboxes |
| Find replies to Bob's note | Bob's inboxes with the original event filter |
| Publish Alice's note | Alice's outboxes |
| Alice replies to Bob | Alice's outboxes and Bob's inboxes |
| Alice reacts to Carol's reply | Alice's outboxes and Carol's inboxes |

An inbox relay may restrict who can read replies. Successful publication means
that a relay accepted the event. Visibility to other readers depends on relay
policy. See [inbox broadcasting](gossip-inbox.md) for event-specific rules.

## Application choices

Configure reads and writes independently. Applications can use the basic
pipelines without installing gossip or making background discovery requests.
Until the pipelines are the default, each policy needs its pipeline switched on.

```dart
final direct = NdkConfig(
  cache: cache,
  eventVerifier: verifier,
  bootstrapRelays: relays,
);

final gossip = Gossip(
  strategy: DynamicStrategy(),
  discoveryRelays: discoveryRelays,
);

final withGossip = NdkConfig(
  cache: cache,
  eventVerifier: verifier,
  bootstrapRelays: relays,
  useRequestPipeline: true,
  useBroadcastPipeline: true,
  requestRoutingPolicy: gossip.requestRouting,
  broadcastRoutingPolicy: gossip.broadcastRouting,
);

final inboxPublishingOnly = NdkConfig(
  cache: cache,
  eventVerifier: verifier,
  bootstrapRelays: relays,
  useBroadcastPipeline: true,
  broadcastRoutingPolicy: gossip.broadcastRouting,
);
```

An app can also install only the request policy. A single instance can reuse
a precomputed following feed and dynamically route profile queries and replies.

```dart
ndk.requests.query(
  filter: Filter(authors: following),
  routingPolicy: gossip.precomputed(followingRelaySet),
);
```

Keep the existing `relaySet:` input for callers that already computed their
own mappings. [Policy precedence](routing.md#selecting-a-policy) applies to all
operations. Bind each policy to its NDK instance at initialization. No global
relay directory or shared account state is required. One `Gossip` therefore serves
one `Ndk`, so the configurations above need an instance each. `gossip.precomputed`
needs an `Ndk` configured with one of the policies of the same `Gossip`.

## Module boundaries

- `GossipRequestRoutingPolicy` turns request filters and coverage requirements
  into pipeline subrequests. It handles initial planning and bounded replanning.
- `GossipBroadcastRoutingPolicy` resolves public recipients and selects the
  author's outboxes and recipient inboxes. It returns a complete initial plan
  and may add targets after a failure. See [policy feedback](routing.md#policy-feedback).
- `RelayDirectory` supplies directional relay associations, evidence, freshness
  and unresolved keys. Both policies use the same directory.
- `RelayDiscovery` refreshes missing associations through a restricted query
  port. `RelayRanking` scores the resulting candidates using a read-only
  snapshot of health and connectivity.

The module receives lookup, storage and observation ports. NDK supplies
adapters during initialization. Keep sockets, signing, verification, AUTH,
reconnects, retries and completion in the execution and delivery layers.

## Two strategies

| Decision | Precomputed strategy | Dynamic strategy |
| --- | --- | --- |
| Origin | Relay sets | JIT |
| Timing | Prepare reusable mappings for a known group | Resolve only the keys needed for this operation |
| Coverage | Store an assignment per key and direction | Calculate missing coverage from current observations |
| Health | Use recent health samples when preparing mappings | Prefer healthy, already connected candidates when eligible |
| Failure | Recompute affected assignments | Ask for another candidate for uncovered keys |
| Typical use | Following feeds and recurring subscriptions | Profile lookups, mentions and individual interactions |

Both strategies consume the same evidence and respect the same destination
restrictions. A precomputed mapping can be reused until membership, direction,
relay metadata or policy changes. Cache its inputs and coverage alongside it.
Do not treat an active connection as evidence that a user chose that relay.

For reads, rank by how many still-uncovered keys each candidate serves, then by
health and connection reuse. Count distinct normalized URLs toward each key's
requested coverage. Preserve deterministic tie breaking. For writes, use the
eligible declared destinations within the configured limits. A minimal read
cover can omit inboxes where a recipient expects delivery.

## Shared relay directory

The proposed lookup interface returns one result per requested pubkey, including
keys for which no usable relay was found.

```dart
abstract interface class RelayDirectory {
  Future<RelayLookupResult> resolve(
    Set<String> pubkeys, {
    required RelayDirection direction,
  });
}
```

Each association carries its source, direction, time last checked and relay
URL. Retain the original signed event separately from derived mappings.

| Priority | Evidence | Use |
| --- | --- | --- |
| 1 | User-configured association | Apply the caller's explicit direction and restrictions |
| 2 | Latest verified [NIP-65](https://github.com/nostr-protocol/nips/blob/master/65.md) event | `read` identifies an inbox, `write` an outbox, an unmarked `r` both |
| 3 | Legacy kind-3 relay declarations | Use when no authoritative list exists and legacy fallback is enabled |
| 4 | `nprofile`, NIP-05 and tag hints | Candidates for bounded discovery or opt-in fallback |
| 5 | Observed event sources | Evidence that a relay carried a particular event |

For equal timestamps, use the [NIP-01](https://github.com/nostr-protocol/nips/blob/master/01.md)
replaceable-event tie breaker. Distinguish an absent list from a verified list
with no entries for the requested direction. A write-only declaration must
never become an inferred inbox. Filter ignored, blocked and invalid URLs before
ranking. Keep the configured discovery relays separate from publish targets.

### Discovery without recursion

1. Read fresh associations from the cache. Batch missing and stale pubkeys.
2. Ask the discovery adapter for relay metadata using direct requests pinned
   to allowed discovery relays. Bypass the gossip policy, even if it is the
   default. With no permitted discovery target, return unresolved keys.
3. Use the normal verification path. Store the winning signed event intact,
   then derive the directory projection. Track when discovery ran separately
   from the event's creation time.
4. Share concurrent lookups with matching relay and auth constraints. Cancel
   unused work when the last consumer leaves. Bound the total lookup time,
   batch size, response size and concurrency.
5. On timeout, keep usable stale data and report incomplete discovery. Cache
   confirmed misses briefly. Do not treat a failed query as proof of absence.

The same bypass applies to referenced-event lookups. Keep discovery independent
of the full `UserRelayLists` use case, which currently depends on both
`Requests` and `Broadcast`. Reuse its lookup logic through a narrower adapter
to avoid a dependency cycle.

## Request planning and recovery

Route author filters to outboxes and mention filters to inboxes. For a thread
lookup by event ID, resolve the author from supplied context or a verified
event before choosing inboxes. Keep the original event constraint. For filters
with several constraints, split only the selected keys and retain every other
constraint. Group the resulting filters by relay.

Record which keys each indexed subrequest covers. On a failed subrequest,
use its plan version and index to select replacements only for uncovered keys.
Exclude attempted or blocked candidates. Bound replan depth and elapsed time.
Return `PlanNotProduced` when candidates run out. The collector owns termination.
The collector asks for one follow-up per failed subrequest, so several failures
within one plan are replaced independently. Reaching the depth limit accepts the
failure. Preserve live subscriptions until cancellation.

## Verification

- Test both strategies with the same offline directory and health fixtures.
  Verify filter splitting, uncovered keys, stale mappings and deterministic ties.
- Test all four combinations of read and write policies. Disabled directions
  perform no automatic gossip lookups. Explicit targets bypass both policies.
- With a cold cache, one bounded metadata lookup serves concurrent eligible
  operations. A discovery request cannot recursively invoke gossip.
- Simulate failure, exhausted alternatives, cancellation during discovery and
  reconnect. Check that healthy subscriptions stay active and cleanup leaves
  no pending lookup, timer or wire subscription.
- Compare latency, opened connections, relay coverage and duplicate sends
  against the legacy fixtures before deprecating either engine.

## Remaining work

- `nprofile` and NIP-05 relays are not fed into the directory yet. Tag hints are
  only used for publishing, with `useInferredRelays`.
- Referenced events are looked up in the cache, not on relays. A thread request for
  an uncached event goes to the fallback relays.
- The author's relay list is not sent along with publications, see
  [missing metadata](gossip-inbox.md#missing-metadata-and-privacy).
- Zap requests do not add the inboxes of the recipient to their `relays` tag. The
  application passes them.
- The comparison with the legacy engines is part of phase 7.
