---
icon: broadcast
order: 99
---

!!!
This page first covers the engines, which are the default. A newer way that works
without an engine is described in [gossip on the pipelines](#gossip-on-the-pipelines-experimental).
!!!

The simplest way to enable inbox/outbox (gossip) is to use the `JIT` engine, as it does everything automatically.

```dart
  final ndkConfig = NdkConfig(
    engine: NdkEngine.JIT,
    cache: cache,
    eventSigner: eventSigner,
    eventVerifier: eventVerifier,
  );

  final ndk = Ndk(ndkConfig);
```

For more granular control you can use the `RELAY_SETS` engine.

```dart
NdkEngine.RELAY_SETS,
```

To make use of gossip you need to pass a `RelaySet` to the usecase.

[!ref](/usecases/relay-sets.md)

## Broadcast using Outbox

When you use ndk without getting `nip65` data first, you will get a warning like:

```text
broadcast - could not find nip65 data for ${eventToPublish.pubKey}, using DEFAULT_BOOTSTRAP_RELAYS for now.
Please ensure nip65Data exists to use the outbox model => UserRelayLists use case
```

When nip65 data is in the cache ndk picks it up automatically. To populate the cache, you can use the `UserRelayLists` use case.

```dart
await ndk.userRelayLists.getSingleUserRelayList("<pubKey>");
```

You don't have to save the result, it's enough to call the method so the data is in the cache.

### new account

If you are creating a new account, you can use the `UserRelayLists` use case to set the `RelaySet` for the new account.\
The data will be published to the nostr network and saved in the cache.

```dart
await ndk.userRelayLists.setInitialUserRelayList(UserRelayList(
 refreshedTimestamp: 0, // ok to init with 0
 createdAt: 0, // ok to init with 0
 pubKey: "<pubKey>",
 relays: {
      "wss://relay.readonly.example": ReadWriteMarker.readOnly,
      "wss://relay.writeonly.example": ReadWriteMarker.writeOnly,
      "wss://relay.readwrite.example": ReadWriteMarker.readWrite,
 },
))
```

## Gossip on the pipelines (experimental)

`Gossip` brings the outbox model to the request and broadcast pipelines. It looks
up missing relay lists by itself, so you do not have to fill the cache first. The
API is experimental and may change.

```dart
final gossip = Gossip(
  discoveryRelays: ['wss://purplepag.es', 'wss://relay.example.com'],
);

final ndk = Ndk(
  NdkConfig(
    cache: cache,
    eventVerifier: eventVerifier,
    bootstrapRelays: ['wss://relay.example.com'],
    useRequestPipeline: true,
    useBroadcastPipeline: true,
    requestRoutingPolicy: gossip.requestRouting,
    broadcastRoutingPolicy: gossip.broadcastRouting,
  ),
);
```

`discoveryRelays` are asked for relay lists (NIP-65). Being a discovery relay only
adds it as a destination for the relay lists of your user. It still receives other
events when it is also a bootstrap relay, or an outbox or inbox somebody declared.
`bootstrapRelays` are used when nobody declared a relay.

!!!warning
A routing policy has no effect unless its pipeline is on: `useRequestPipeline` for
`requestRoutingPolicy`, `useBroadcastPipeline` for `broadcastRoutingPolicy`.
!!!

Create one `Gossip` per `Ndk`. Sharing it between two throws a `StateError`.

### Only reading or only publishing

The two directions are independent. Leave out `requestRoutingPolicy` to read from
your bootstrap relays and still deliver replies to inboxes, or leave out
`broadcastRoutingPolicy` for the opposite.

### Where events are read from

| Filter | Relays |
| --- | --- |
| `authors` | outboxes of the authors |
| `#p`, `#P` | inboxes of the people mentioned |
| `#e`, `#E`, `#a`, `#A`, `#q` | inboxes of the author of the event referred to |
| anything else, such as `ids` or `search` | bootstrap relays |

The first row that matches decides. The author of an event given by id is only
known when that event is in the cache, otherwise the bootstrap relays are asked.
The same goes for people without a relay list.

Each user is read from two relays if possible. Set `desiredCoverage` on a request
to change that. When a relay fails, another one takes over for the users it
served.

### Where events are published

To the outboxes of the author and the inboxes of everybody the event is meant for.
See [who receives what](/usecases/broadcast.md#who-receives-what), which also shows
how to check whether an inbox was reached and how to retry the ones that were not.

### Outdated relay lists

Relay lists are kept in the cache and looked up again after six hours, and after a
restart. A request does not wait for that: it uses the cached lists, while newer
ones are looked up in the background for the next request. It only waits, for
`lookupTimeout` at most, for users without a cached list. `PrecomputedStrategy` also
remembers who has none, and does not wait for them either.

Broadcasts do wait for newer lists, as an event is only sent once.

### Choosing a strategy

`DynamicStrategy` is the default. It picks relays anew for each request, which
suits profiles, threads and single lookups.

`PrecomputedStrategy` keeps to its picks for a day. It suits feeds that are
requested again and again:

```dart
final gossip = Gossip(
  discoveryRelays: discoveryRelays,
  strategy: PrecomputedStrategy(),
);
```

The picks are saved in the cache of the `Ndk`, so that a persistent one brings them
back after a restart. Pass `isPersistent: false` to keep them in memory only, and
`maxAge` to change how long they are kept.

There is no point at which all picks are made anew. Each user gets another one when:

| What happened | What is picked anew |
| --- | --- |
| nobody asked for the user before | that user |
| the pick is older than `maxAge` | that user. Picks loaded from the cache count as old as the oldest of them |
| a relay fails during a request | the users it served, without that relay |
| a relay is blocked or refused by `isAllowed` | its users |
| a request wants a higher `desiredCoverage` | its users |
| the pick came from an outdated relay list | that user, once the lookup in the background is done |

A new relay list of a user therefore counts after a day at the latest, or when the
next pick is made.

If you already have a [relay set](/usecases/relay-sets.md), use it for single
requests. Users it does not cover are looked up, and relays that fail are replaced:

```dart
final feedRouting = gossip.precomputed(followingRelaySet);

ndk.requests.query(
  filter: Filter(authors: following, kinds: [1]),
  routingPolicy: feedRouting,
);
```

Keep `feedRouting` and pass it again next time. Requests can only share relay
subscriptions when they use the same policy.

### What gossip leaves alone

- Relays you name with `explicitRelays`, `specificRelays` or `customRelays`, and a
  `relaySet`, are used as they are. Nothing is looked up. An empty list sends a
  broadcast nowhere, while a request with one goes to the bootstrap relays.
- Direct messages and other private kinds (4, 13, 14, 15, 444, 445 and 1059),
  ephemeral events and events of relay-based groups (with an `h` tag) go to the
  bootstrap relays. [Direct messages](/usecases/dms.md) have their own inbox list.

### Options

| Option | Default | Purpose |
| --- | --- | --- |
| `strategy` | `DynamicStrategy()` | how relays to read from are picked |
| `configuredRelays` | none | relays per public key that replace the declared ones |
| `useContactLists` | `false` | also read relays from kind 3 events, for users without a NIP-65 list |
| `useInferredRelays` | `false` | also publish to relays that tags suggest, for recipients without a relay list |
| `isAllowed` | allows all | refuse relays by url. `blockedRelays` and `ignoreRelays` are always refused |
| `allowLocalRelays` | `false` | also use relays on the device or in private networks that other people name |
| `recipientsOf` | by event kind | name the recipients of your own event kinds |
| `maxRecipients` | 50 | recipients of one broadcast |
| `maxInboxRelays` | 5 | inboxes used of each recipient |
| `maxBroadcastRelays` | 50 | relays of one broadcast |
| `maxRequestRelays` | 200 | relays of one request, bootstrap relays not counted |
| `lookupTimeout` | 4 seconds | how long to look for relay lists, at most half of the operation's timeout |

For example, to notify the people tagged in an event kind NDK does not know:

```dart
final gossip = Gossip(
  discoveryRelays: discoveryRelays,
  recipientsOf: (event) => event.kind == 31923 ? event.pTags : null,
);
```

Returning `null` leaves the decision to NDK.

### Privacy

Gossip connects to relays that other people chose, and those learn your IP
address. Use `isAllowed` to restrict which relays are contacted. Whether they learn
which account you authenticate as is up to the
[authentication](/concepts/nip42-auth.md) settings. Publishing an event shows its
author to the relay anyway, so it can tie your IP address to that public key even
without authentication.

Anybody can put `ws://127.0.0.1` or an address of your home network in their relay
list. Gossip ignores such local addresses, unless they are among your
`bootstrapRelays`, `discoveryRelays` or `configuredRelays`. This also applies to a
local relay in the list of your own user, so configure it there. During development
with relays on your machine, set `allowLocalRelays`. A public name that leads to a
private address is not recognized.
