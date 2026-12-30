---
icon: arrow-up-right
---

[!badge variant="primary" text="low level"]

## Example

```dart
  final myBroadcast = ndk.broadcast.broadcast(
      nostrEvent: Nip01Event(
        pubKey:
            '3bf0c63fcb93463407af97a5e5ee64fa883d107ef9e558472c4eb9aaaefa459d',
        kind: 1,
        tags: [],
        content: 'Hello, World!',
      ),
    );
    final result = await myBroadcast.broadcastDoneFuture;
    for (final relayResponse in result) {
      print(
          "broadcast on ${relayResponse.relayUrl}:  ${relayResponse.broadcastSuccessful}");
    }

```

!!!
You might encounter a warning about missing `nip65` data. You can ignore this warning to use NDK with your specified/default relays.\
If you want to use the outbox model, check out the [enabling gossip](/guides/enabling-gossip.md#broadcast-using-outbox) guide (recommended).
!!!

## Reactions

Pass the event you react to, so the reaction can reach its author:

```dart
ndk.broadcast.broadcastReaction(
  event: targetEvent,
  relayHint: 'wss://relay.example.com',
  reaction: '🔥',
);
```

The reaction carries the [NIP-25](https://github.com/nostr-protocol/nips/blob/master/25.md)
tags for the id, author and kind of `targetEvent`, plus its coordinate when it
is addressable and its `d` tag is at most 1024 characters long. With the
inbox/outbox model it goes to your write relays and to the read relays of the
author, as long as the author's relay list is in the cache. `customRelays` sends
it to those relays only.

`relayHint` is optional. It names a relay where `targetEvent` can be found. The
hint is published in the reaction, so never pass a URL with a secret in its
path. A hint that is not a valid relay URL, or that has a query or fragment, is
ignored.

If you only have the id, use `eventId` instead. That reaction does not name the
author, so it is not sent to their read relays. Passing both `event` and
`eventId`, neither of them, or `relayHint` with `eventId` throws an
`ArgumentError`.

## Replies, comments, quotes and reposts

Each of these takes the event it refers to and builds the tags for you:

```dart
ndk.broadcast.broadcastReply(event: note, content: 'I agree');

ndk.broadcast.broadcastComment(event: article, content: 'Great article!');

ndk.broadcast.broadcastQuote(
  event: note,
  content: 'Worth reading nostr:nevent1...',
);

ndk.broadcast.broadcastRepost(
  event: note,
  relayHint: 'wss://relay.example.com',
);
```

| method | refers to | tagged people |
| --- | --- | --- |
| `broadcastReply` ([NIP-10](https://github.com/nostr-protocol/nips/blob/master/10.md)) | a kind 1 note | its author, the known thread root author, `mentions` and the participants it lists |
| `broadcastComment` ([NIP-22](https://github.com/nostr-protocol/nips/blob/master/22.md)) | any other event, or another comment | its author and `mentions`. The root author is tagged with `P` |
| `broadcastQuote` ([NIP-18](https://github.com/nostr-protocol/nips/blob/master/18.md)) | any event | its author and `mentions` |
| `broadcastRepost` ([NIP-18](https://github.com/nostr-protocol/nips/blob/master/18.md)) | any signed event | its author |

With the inbox/outbox model the event goes to your write relays and to the read
relays of everyone in a `p` tag whose relay list is in the cache. `P` tags are
not used for routing. [Gossip on the pipelines](#who-receives-what) goes further.

- `mentions` takes hex public keys. Anything else throws an `ArgumentError`.
- `relayHint` follows the same rules as for [reactions](#reactions). Only a
  repost requires it, and throws an `ArgumentError` when it is not usable.
- A reply stops copying participants from the note once it tags 32 people.
  Authors and `mentions` are never left out.
- A quote does not change your `content`. Put the `nostr:` link in it yourself.
- A repost embeds the event, unless it is protected (NIP-70) or larger than
  64 KiB.

`UnreferenceableEventException` is thrown, and nothing is sent, when the event
cannot be referred to correctly: a repost of an unsigned event, or a reply to a
comment that names no valid root.

## Who receives what

With [gossip on the pipelines](/guides/enabling-gossip.md#gossip-on-the-pipelines-experimental)
an event goes to your outboxes and to the inboxes of these people:

| event | recipients |
| --- | --- |
| note without mentions | nobody else |
| note with mentions | everybody mentioned |
| reply | the authors of the note and of the thread root, and the participants tagged |
| reaction | the author of the event reacted to, not the other participants |
| repost, quote | the author of the event, and everybody mentioned |
| comment | the authors of the root and of the parent, and everybody mentioned |
| deletion | those of the deleted event, if it is known |
| lists, profiles and other kinds | nobody else, unless `recipientsOf` names them |

Only people the event tags, or who wrote an event it refers to, are recipients.
Somebody who replied elsewhere in the thread is not. A relay that is on several of
these lists receives one copy. If an inbox fails, the next one that person declared
is tried.

### Was it delivered?

`broadcastDoneFuture` lists relays. `deliveryDone` also tells whom they serve:

```dart
final response = ndk.broadcast.broadcastReply(event: note, content: 'I agree');
final delivery = await response.deliveryDone;

if (delivery != null) {
  print('on ${delivery.publication.accepted} of your relays');
  for (final MapEntry(key: pubkey, value: inboxes)
      in delivery.recipients.entries) {
    print('$pubkey: on ${inboxes.accepted} of ${inboxes.targets} inboxes');
  }
  print('no known inbox: ${delivery.unresolvedRecipients}');
}
```

`deliveryUpdates` is a stream of the same, to show progress. An accepted event is on
the relay, which does not mean that the person has seen it.

Both need `useBroadcastPipeline`. Without it, `deliveryDone` is `null` and
`deliveryUpdates` is empty. They work without gossip too, but then there are no
recipients to report.

## Relay authentication (NIP-42)

Some relays only accept an event from a client that authenticated. The `auth`
parameter says which identity the broadcast may be attributed to, exactly like
on [requests](/usecases/requests.md#relay-authentication-nip-42):

```dart
final myBroadcast = ndk.broadcast.broadcast(
  nostrEvent: report,
  auth: const AuthPolicy.never(),
);
```

| policy | connection | what a relay learns |
| --- | --- | --- |
| `AuthPolicy.never()` | anonymous, always | nothing. A relay that refuses the event without an identity simply does not accept it |
| `AuthPolicy.allow(a)` | anonymous, moves to one bound to `a` once the relay refuses | who you are, but only after that relay asked |
| `AuthPolicy.require(a)` | bound to `a` from the start | who you are, as soon as it sends a challenge |

Without `auth`, a broadcast reveals no identity. With an [`AuthHandler`](/concepts/nip42-auth.md#authhandler), a refused
event authenticates as its author when a registered account matches, as the
logged-in account otherwise, where the handler agrees.

The account does not have to be one NDK knows: `allow` and `require` take the
`Account` itself, so an identity you built on the spot works.

If `require` names an account that cannot sign, no connection can carry the
event. Rather than fall back to the anonymous one, which is what `require`
rules out, nothing is sent and `broadcast` itself throws
`BroadcastAuthUnavailableException`.

### Across a restart

A signer is never written to disk, only the policy is, as `never`,
`allow:<pubkey>` or `require:<pubkey>`. That matters for the background retries
described below, not for the broadcast you are awaiting.

- `never()` survives a restart whole, because it names nobody. A relay that
  refuses such an event is a final answer, so it is not retried at all.
- `allow` and `require` resolve their pubkey through the accounts NDK holds. A
  retry therefore needs that account to be registered again after a restart.
- An identity no account can sign for parks the delivery in
  `EventDeliveryStatus.needsAction` instead of going out as somebody else. You
  see it through `loadPendingDeliveries()`, and you resume it by broadcasting
  the same event again with the account in hand.

## When to use

Broadcast should be used when your use case has no broadcasting method. \
Signing is done automatically, and you can specify a custom signer just for one broadcast. \
By default, the inbox/outbox model is used for broadcasting looking at the event data (e.g. if it's a reply) you can also specify specific relays to broadcast to.

## Local-first behavior

NDK keeps delivery state for locally created events in the configured cache backend.

That means:

- an event may be visible locally before every relay accepts it
- pending delivery can survive app restarts when the cache backend is persistent
- if signing is delayed by an external signer, the unsigned event can still stay queued locally
- retries can continue later when relays are reachable again
- replaceable events only keep retrying the newest visible version

With `MemCacheManager`, this state exists while the process is alive. With a persistent `CacheManager`, it also survives restarts.

## Retry behavior

Background delivery retries are not identical for every event.

Current behavior includes:

- replaceable events retry as latest-state-only delivery
- ephemeral events are not kept for retry
- some control-style events can use faster retry behavior
- relay responses classified as permanent failure stop retry for that relay target
- relay responses classified as transient failure remain retryable
- external signer flows can also be retried in the background before relay delivery continues

### Sending once without retry

`retryDelivery: false` keeps one broadcast out of pending delivery:

```dart
ndk.broadcast.broadcast(
  nostrEvent: event,
  specificRelays: ['wss://relay.example.com'],
  retryDelivery: false,
);
```

No delivery record is written for that event, so nothing retries it whatever the
relays answer, and it never shows up in `loadPendingDeliveries()`. The other
`broadcast...()` methods on this page and `broadcastDeletion()` take the same
parameter.

By default only broadcasts to specific relays are enrolled, so a gossip broadcast is
not retried unless you [turn that on](#retrying-gossip-broadcasts).

To turn background retries off for the whole client instead, use
`NdkConfig(pendingDeliveryRetriesEnabled: false)`. That one keeps persisting
delivery state, it only stops replaying it.

### Retrying gossip broadcasts

With the broadcast pipeline, `retryRoutedBroadcasts` (experimental) also retries
broadcasts that name no relays:

```dart
NdkConfig(
  cache: cache,
  eventVerifier: eventVerifier,
  useBroadcastPipeline: true,
  broadcastRoutingPolicy: gossip.broadcastRouting,
  retryRoutedBroadcasts: true,
);
```

Outboxes and inboxes that did not accept the event are tried again, also after a
restart when the cache is persistent. Relays that already have it are skipped, and
so are relays that were blocked in the meantime.

- An event is stored for retry once its relays are chosen. If the app stops before
  that, nothing is retried.
- For recipients without a known inbox, NDK looks again after 1, 5 and 30 minutes.
  This does not survive a restart.

## External signer retry behavior

When you broadcast through an external signer such as `Nip46EventSigner`,
`Nip07EventSigner`, or `Nip55EventSigner`, signing and relay delivery are treated
as separate steps.

Current behavior:

- if the signer does not complete immediately, the event can remain queued locally
- once signing succeeds later, NDK can continue relay delivery for that same event
- if the signer depends on network transport, retries are biased toward moments when the signer transport looks reachable again
- if the signer succeeds while some target relays are still offline, delivery to those relays can still continue later

In practice this means apps can treat delayed external signing as part of the same
local-first publish flow instead of having to rebuild the publish manually.

## Delivery policy

NDK uses an internal `DeliveryPolicy` for local-first broadcast retry handling.

Current policy selection is automatic:

- ephemeral events use `doNotRetry`
- deletion events use `highPriorityControl`
- replaceable and addressable events use `latestStateOnly`
- other events use `persistentEventual`

This policy is currently **not configurable** through `ndk.broadcast.broadcast()`,
`NdkConfig`, or a per-event override.

That means:

- you cannot choose a custom retry/backoff profile for one broadcast
- you cannot inject your own delivery policy classifier
- the practical way to influence policy today is through the event kind you publish
- the one per-broadcast control is `retryDelivery: false`, which skips retry entirely

Examples:

- `kind:5` deletions get faster control-style retries
- replaceable kinds only keep retrying the newest visible version
- ephemeral kinds are not persisted for background retry

## Relay targeting

Broadcast targeting can include more than author outbox relays.

Depending on the event, NDK may target:

- explicit relays
- author write relays
- inbox/read relays of the pubkeys in the event's `p` tags, e.g. for replies and
  for reactions sent with `event`

Delivery targets are tracked separately from source provenance.
