# Gossip inbox broadcasting

**Status** — Implemented as an opt-in write policy in [#1052](https://github.com/relaystr/ndk/pull/1052), which
is open, for the [pipeline migration](routing.md).
[Optional gossip routing](gossip.md) describes the shared directory, strategies
and configuration. This specification covers public events and delivery.

## Goal

Alice replies to Bob. Their relay sets have no overlap. Alice's followers can
find the reply in her outboxes. Bob can find it in his inboxes. Carol can
query Bob's inboxes for replies to his note where relay access permits.
This is the public content model described by [Mike Dilger](https://mikedilger.com/gossip-model/).

## Behavior of the engines

Local mock-relay experiments with [JitEngine](../packages/ndk/lib/domain_layer/usecases/jit_engine/jit_engine.dart)
and [RelaySetsEngine](../packages/ndk/lib/domain_layer/usecases/relay_sets_engine.dart)
confirmed that a correctly tagged event reaches cached inboxes in both engines.
Explicit broadcast targets bypass gossip. These gaps motivate the new policy.

| Observation | Consequence |
| --- | --- |
| [broadcastReaction](../packages/ndk/lib/domain_layer/usecases/broadcast/broadcast.dart) called with only an `eventId` emits only an `e` tag | The referenced author gets no inbox route even when the target is cached. Callers that pass `event` are not affected. |
| Both engines rely on cached lists and lowercase `p` tags | Cold-cache recipients and authors referenced only by `e` can be missed. So can the root author of a nested NIP-22 comment, who is only in `P`. |
| Outbox sends start before inbox registration | A fast outbox can complete `broadcastDoneFuture` before an inbox is counted. |
| Engines select outbox and inbox URLs separately | A relay serving both roles can receive the event twice. |
| Both engines route public mute lists to listed users. Only JIT skips follow lists. | List membership can trigger unintended delivery. |
| [UserRelayLists](../packages/ndk/lib/domain_layer/usecases/user_relay_lists/user_relay_lists.dart) reconstructs relay metadata | The cached projection can lose the original signature needed for redistribution. |

[PendingBroadcastDelivery](../packages/ndk/lib/domain_layer/usecases/broadcast/pending_broadcast_delivery.dart)
enrolls only explicit-relay broadcasts there. On the pipeline,
`NdkConfig.retryRoutedBroadcasts` adds the others.

## Target behavior

| Alice publishes | Destinations |
| --- | --- |
| Plain public note | Alice's outboxes |
| Note mentioning Bob | Alice's outboxes and Bob's inboxes |
| Direct reply to Bob | Alice's outboxes and inboxes of Bob and included participants |
| Reply to Carol in Bob's thread | Alice's outboxes and inboxes of Carol, Bob and included participants |
| Reaction to Carol's reply | Alice's outboxes and Carol's inboxes |
| Repost or quote of Bob | Alice's outboxes and Bob's inboxes, plus explicit mentions |
| Comment on Bob's article | Alice's outboxes and Bob's inboxes |
| Reply to Carol's article comment | Alice's outboxes and inboxes of Bob, Carol and explicit mentions |
| Follow or mute list | Alice's outboxes only |
| Public deletion request | Alice's outboxes and permitted destinations recorded for the original public event |
| Relay list update | Declared write relays, configured discovery relays and permitted previous relays |
| [NIP-17](https://github.com/nostr-protocol/nips/blob/master/17.md) message | Dedicated DM path using kind-10050 relays |
| Explicit broadcast | Only the caller's permitted destinations, even when none remain |

## From event to plan

1. The event builder constructs protocol tags before calculating the event ID
   and signing. This works even when gossip is disabled.
2. The broadcast pipeline applies destination restrictions and explicit
   overrides. Direct publishing skips recipient resolution and discovery.
3. For eligible public events, `GossipBroadcastRoutingPolicy` identifies
   recipients and looks up the author's outboxes and recipients' inboxes in
   the [shared directory](gossip.md#shared-relay-directory). Either strategy
   can supply the mappings. Keep the existing limit of five inbox relays per
   recipient initially. Also bound total recipients, targets and lookup time.
4. Return a `BroadcastPlan` keyed by normalized relay URL. Keep each target's
   roles, covered pubkeys and evidence, plus unresolved recipients, skipped
   destinations and reasons. Keep routing metadata local.
5. The broadcast collector registers every target before the coordinator sends
   the first `EVENT`. Dispatch with bounded concurrency. Every target appears
   in the response even if still pending at early completion.

For a reply to Carol in Bob's thread, this plan gives six logical destinations
and four initial sends.

| Relay | Roles |
| --- | --- |
| A | Alice's outbox |
| B | Alice's outbox and Bob's inbox |
| C | Bob's inbox and Carol's inbox |
| D | Carol's inbox |

One acceptance from C counts toward both inboxes. An auth retry or later
delivery retry is separate from deduplicating the initial sends.

## Recipient resolution

### Replies and mentions

Build [NIP-10](https://github.com/nostr-protocol/nips/blob/master/10.md) kind-1
replies with a single `root` marker for a direct reply. Nested replies retain
the root and add a `reply` marker for the parent. Include the parent author,
inherited `p` tags, known root author and explicit mentions. Use valid relay
and author hints where available. Deduplicate pubkeys.

For an existing signed event, preserve all bytes covered by the signature.
Use valid tags and author hints, then cached references or an allowed bounded
lookup to resolve missing authors. Record unresolved references. Routing an
`e`-only reply to an inbox cannot make it match a relay's `#p` filter.

[#1027](https://github.com/relaystr/ndk/pull/1027) adds `broadcastReply` with this layout.

### Reactions

Since [#1026](https://github.com/relaystr/ndk/pull/1026), the helper accepts a target event, which supplies enough
information to construct tags immediately. Calls with only an `eventId` keep
working and tag only the ID.

```dart
ndk.broadcast.broadcastReaction(
  event: targetEvent,
  reaction: "🔥",
);
```

For a kind-1 target with a known hint, build these
[NIP-25](https://github.com/nostr-protocol/nips/blob/master/25.md) tags.

```json
[
  ["e", "<event-id>", "<relay-hint>", "<target-pubkey>"],
  ["p", "<target-pubkey>", "<relay-hint>"],
  ["k", "1"]
]
```

Include an `a` coordinate for addressable targets. Keep the target last among
any `e` and `p` tags. Do not copy the target's thread participants. Offer an
async helper for callers who want to resolve an ID before building the event.
A caller with an already signed reaction can still use routing-only lookup.

### Other events

- [NIP-18](https://github.com/nostr-protocol/nips/blob/master/18.md) reposts
  use the referenced author. Preserve the required relay hint for kind 6.
  Quotes use `q` and stay distinct from thread replies. Refuse to repost an
  unsigned event, which may be a private message.
- [NIP-22](https://github.com/nostr-protocol/nips/blob/master/22.md) comments
  use uppercase root tags including `P` and lowercase parent tags including
  `p`. Resolve recipients from both, so the root author of a nested comment is
  reached. External references without an author add no recipient.
- Treat list contents as data. For unknown public kinds, use author outboxes
  unless the app supplies a recipient resolver. Private events and dedicated
  protocols stay outside public gossip.
- For [NIP-09](https://github.com/nostr-protocol/nips/blob/master/09.md)
  deletion, obtain original public targets before removing local records.
  Reapply destination restrictions and keep private delivery history separate.

[#1027](https://github.com/relaystr/ndk/pull/1027) adds `broadcastRepost`, `broadcastQuote` and `broadcastComment`.

### Untrusted input

A target event is chosen by its author, who may be hostile. Event builders
bound what they copy from it before signing. Routing limits apply later and
cannot shrink an event that is already signed.

- **Relay hints** become public and permanent once signed. Accept only valid
  relay URLs without a query or fragment, since either can carry an access
  token. Drop a rejected hint instead of shortening it, because the shorter URL
  may name another endpoint. Apply the same check to hints NDK selects itself.
  Prefer relays the target's author declared over the URL of a current
  connection, whose path may also hold a secret.
- **Copied tag values** such as `d` have a length limit. Omit an oversized
  optional tag and never truncate it, because the result names another event.
  When the tag is required, fail with a typed error.
- **Inherited `p` tags** are capped when a reply is built. Keep the parent
  author, root author and explicit mentions first, then fill the remaining
  places in tag order. Without a cap, a hostile note inflates every reply and
  directs the client to inbox relays that its author chose, which exposes the
  user's IP address and identity.
- **Already signed events** keep their bytes. Apply the recipient and target
  limits when planning, and report the recipients that were left out.

[#1026](https://github.com/relaystr/ndk/pull/1026) and [#1027](https://github.com/relaystr/ndk/pull/1027)
start with these builder limits.

| Input | Limit |
| --- | --- |
| Relay hint | 512 characters |
| Copied tag value | 1024 characters |
| `p` tags in a reply before inheriting stops | 32 |
| Event embedded in a repost | 64 KiB, otherwise empty content |

## Missing metadata and privacy

Resolve missing or stale lists through [bounded discovery](gossip.md#discovery-without-recursion).
Separate failure to locate an inbox from failure to publish to an identified
relay. An unavailable recipient must not prevent delivery to known outboxes.
If the author's list is missing, use only a configured public publishing
fallback. Never expand to every connected relay.

| Policy | When the recipient has no declared list |
| --- | --- |
| Declared destinations only, proposed default | Send to known destinations and report the unresolved recipient. |
| Bounded fallback, opt-in | Also try a limited set of permitted hints or observed parent sources. Mark these targets as inferred. |
| Wider propagation, future option | Allow additional ranked candidates within explicit application limits. |

Keep inferred delivery separate from declared inbox coverage. An event source
alone gives no guarantee that a recipient reads there. Validate relay URLs,
respect ignored and blocked relays and apply the caller's NIP-42 policy.
Discovery alone grants no permission to publish to an indexer.

[NIP-65](https://github.com/nostr-protocol/nips/blob/master/65.md) recommends
sharing the author's relay list with publication destinations. When enabled,
send the latest verified signed list separately, deduplicate by list ID and
destination, and prevent recursive redistribution. Keep its outcomes separate
from the public event's acknowledgements. This is not implemented yet.

## Delivery semantics

Preserve `considerDonePercent` as a compatibility setting for when the response
can finish. Track actual relay acceptance separately. Four successful outboxes
and one rejected inbox mean the event was published and Bob's inbox coverage
is zero. Distinguish pending, rejected, timed out, skipped and unresolved
destinations. An acknowledgement cannot confirm that Bob saw the event.

`NdkBroadcastResponse.deliveryDone` reports this. Persistent delivery is opt-in
through `NdkConfig.retryRoutedBroadcasts`. It starts once the relays are chosen, and
looks for missing inboxes again only while the app runs. Role-based completion
requirements are left for later.

Persist the signed event, original target roles, auth restrictions and
per-relay outcomes. Retry eligible failures on reconnect or schedule. Skip
acknowledged targets, respect `retryDelivery: false` and never re-enroll a
retry. Re-resolve missing destinations only within the original policy and
current permissions. Never expand a caller's explicit destination list.

## Implementation and acceptance

Follow the [shared migration sequence](routing.md#migration). Phase 4 provides
direct publishing. Phase 5 adds the policy and event helpers. Phase 6 adds
coverage and durable delivery. Later tuning can use relay health, configurable
limits and opt-in inferred associations.

Run deterministic mock-relay tests through the pipeline with precomputed and
dynamic routing. Use legacy engines as migration baselines only.

1. With disjoint outboxes and inboxes and a cold cache, Bob's signed list
   exists only on an indexer. Alice's reply and reaction each reach both
   roles. The indexer receives neither interaction. Verify event signatures.
2. A nested reply reaches the root, parent and tagged participants. A reaction
   to the parent reaches its author without inheriting thread recipients.
3. Resolve a signed `e`-only reply without changing its ID or signature.
   Verify quote, addressable reaction and uppercase comment-root handling.
4. Count actual frames. A shared relay receives one initial copy. A fast outbox
   and slow inbox lookup still produce a response covering all planned targets.
5. Exercise missing metadata, discovery timeout, blocked URLs, duplicates,
   malformed tags, oversized lists and cancellation. Assert bounded work and
   no accidental sends to connected relays.
6. Verify list events, private protocols, disabled gossip and explicit
   overrides, including empty targets. Confirm no unintended discovery or AUTH.
7. Reject Bob's only inbox while accepting every outbox. Check partial coverage
   and ensure early completion never reports a pending relay as successful.
8. Build a reply to a note with thousands of `p` tags and a reaction to an event
   with an oversized `d` tag. Check the caps, the kept recipients and that no
   hint with a query or fragment is ever signed.
9. Restart with pending delivery. Retry only eligible unresolved or failed
   targets. Preserve auth restrictions and test deletion against target history.
