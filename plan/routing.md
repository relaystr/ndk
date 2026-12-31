# Relay routing and pipeline migration

**Status** — Phases 1 to 6 are implemented and opt-in. Steps A1 to B3 are merged,
C1 to C6 are open in [#1052](https://github.com/relaystr/ndk/pull/1052). Phases 7 and 8 are proposed.

NDK should execute requests and broadcasts without requiring gossip. Applications
can enable [gossip routing](gossip.md) for reads, writes, both, or neither.
Preserve the useful relay selection strategies from both engines as policies
that work independently of the transport. See [inbox delivery](gossip-inbox.md)
for the public event rules.

## Starting point

This describes the code before the migration.

- [RequestPipeline](../packages/ndk_core/lib/domain_layer/usecases/request_pipeline/request_pipeline.dart)
  accepts a [RoutingPolicy](../packages/ndk_core/lib/domain_layer/usecases/request_pipeline/routing_policy.dart).
  [PipelineRequestRunner](../packages/ndk/lib/domain_layer/usecases/requests/pipeline_request_runner.dart)
  currently constructs `SimpleRoutingPolicy` with the bootstrap relays.
- [Initialization](../packages/ndk/lib/presentation_layer/init.dart) creates
  `PipelineRelayPool` and `PipelineAuth` when `useRequestPipeline` is enabled.
  It still constructs a legacy engine and `RelayManager`. The two paths have
  separate connections and auth state.
- [BroadcastSender](../packages/ndk/lib/domain_layer/usecases/broadcast/broadcast_sender.dart)
  still calls `NetworkEngine.handleEventBroadcast`. Enabling the request
  pipeline alone leaves publishing, acknowledgements and retries on that path.

## Ownership

| Layer | Responsibility |
| --- | --- |
| `ndk_core` | Generic planning contracts, pipeline execution, connections, authentication, deadlines, cancellation and completion |
| `ndk` | Public use cases, event construction, cache and signer adapters, delivery persistence and wiring in `presentation_layer/init.dart` |
| Optional gossip module | Relay discovery, associations, ranking, coverage, recipient selection and policies that produce plans |

Start the module in `packages/ndk/lib/domain_layer/usecases/gossip/`. Keep its
inputs narrow enough to extract it into `ndk_gossip` once the contracts settle.
After extraction, both `ndk` and `ndk_gossip` depend on `ndk_core`. The host
installs the optional package and supplies its policies to `ndk`. Keep facade
types, concrete cache backends and engine-specific connection state out of the
module's contracts.

## Execution contracts

```text
Requests  -> RequestPipeline   -> RequestRoutingPolicy   -> ExecutionPlan
Broadcast -> BroadcastPipeline -> BroadcastRoutingPolicy -> BroadcastPlan
                    │
                    └── both share PipelineRelayPool and PipelineAuth

When gossip is enabled for either operation

GossipRequestRoutingPolicy   ─┐    ┌─ Precomputed ─┐
                              ├───►│               ├──► RelayDirectory
GossipBroadcastRoutingPolicy ─┘    └─ Dynamic ─────┘
```

The broadcast pipeline is a separate pipeline, not the request pipeline with a
different message. The two share only the components that own relay state.
Each keeps its own routing policy so both contracts stay small and swappable.
C2 renames `RoutingPolicy` to `RequestRoutingPolicy` and keeps a deprecated
alias. Gossip implements each interface against one `RelayDirectory`.

| Operation | Request pipeline | Proposed broadcast pipeline |
| --- | --- | --- |
| Connections and NIP-42 auth | Shared `PipelineRelayPool` and `PipelineAuth` | Same instances |
| Input | `RequestDescriptor` with filters | Signed event and broadcast options |
| Cache stage and deduplication | Cache lookup before routing, event deduplication after | Skipped. The event is signed locally and each target is sent once. |
| Selection | `RequestRoutingPolicy` | `BroadcastRoutingPolicy` |
| Output | `ExecutionPlan` with filters per relay | `BroadcastPlan` with unique targets and routing metadata |
| Coordinator | Sends `REQ` and `CLOSE` | Sends `EVENT` and correlates `OK` |
| Collector | Accounts for results, replans and closes the stream | Accounts for every target, applies completion rules and reports outcomes |
| Persistence | Verified events and provenance | Signed events and eligible delivery targets |

Policies choose destinations. Coordinators run plans. Collectors alone decide
when an operation ends. Keep the two completion protocols separate while
sharing the connection pool and NIP-42 authentication. The pool owns sockets,
reconnects and message correlation and knows nothing about routing or
completion.

### Requests

Inject the policy into `PipelineRequestRunner` at initialization. Reuse
`SimpleRoutingPolicy` for direct routing and caller-supplied relay sets. Pass
the selected policy through to each request, including subscriptions. Preserve
cache delivery, verification, deduplication, pagination and cancellation.

Use the existing initial and replan inputs. A policy can await prepared routing
data, with network discovery delegated to a bounded lookup service. Feed a
replacement plan or `PlanNotProduced` back to the collector. Keep all follow-up
work within the original deadline. Preserve explicit cancellation of open
subscriptions after EOSE.

### Broadcasts

Build a direct publisher first. Preserve the synchronous `NdkBroadcastResponse`
handle while signing and planning run asynchronously. Sign once, or reuse an
already signed event. Freeze the target set and register every target before
dispatch. A fast response must never hide a slower destination.

Extend [PipelineRelayPool](../packages/ndk_core/lib/domain_layer/usecases/request_pipeline/pipeline_connection_pool.dart)
with event publishing and ordinary `OK` handling. Let `PipelineAuth` consume
acknowledgements for its own pending AUTH events first. Match publish responses
by connection identity, connection generation and event ID. Concurrent sends of
the same event on one connection share one frame and its result, each with its
own timeout. A dropped connection ends the wait as disconnected. The pool does
not replay the event, so the coordinator decides whether to send it again.
[#1028](https://github.com/relaystr/ndk/pull/1028) adds this as `PipelineRelayPool.publish`.

Keep local-first persistence and retry scheduling outside routing. Preserve the
origin of each plan so a resolved gossip target cannot accidentally opt into
the explicit-relay retry contract. See [delivery semantics](gossip-inbox.md#delivery-semantics).

Pending deliveries are retried when the pool reaches a relay again. Until D1,
`RelayManager` connectivity stays a second signal: it keeps dialing the
bootstrap relays and may carry the requests of a remote signer. Before removing
it, the pool must keep dialing bootstrap relays that are down, or their
deliveries wait for the periodic retry.

#### Results and errors

Keep the current `NdkBroadcastResponse` API. `broadcastDone` emits the list of
`RelayBroadcastResponse` on every change and `broadcastDoneFuture` completes
with the final list. The collector derives both from its per-target state, so
existing callers see the same shape whichever path publishes.

Improve reporting additively. Signing, planning and invalid-option failures
complete the future with an error, as today. Relay failures are never stream
errors. They are outcomes: accepted, rejected with the relay message, timed out,
auth refused, skipped or unresolved. Phase 6 exposes these outcomes with
target roles and unresolved recipients next to the legacy list. Early
completion through `considerDonePercent` must report remaining targets as
pending, never as successful. Targets still unanswered at the deadline are
timed out, not pending, so pending delivery can retry them.

#### Policy feedback

`BroadcastRoutingPolicy` follows the request contract. It returns a stream of
plans for a stream of inputs: the initial input, then one follow-up input when
the collector sees a target fail. A follow-up carries the failed target, its
outcome and the targets already attempted. The policy may answer with
additional targets or with no plan. The collector registers additional targets
before dispatch and keeps them within the original deadline.

The direct policy never adds targets. A gossip policy may try the next ranked
relay for a recipient whose inbox rejected or timed out. Policies cannot
complete the broadcast, mark a target successful or expand caller-supplied
relays. The coordinator resends after AUTH. Persistent retries stay
outside routing.

## Selecting a policy

1. Caller-supplied `explicitRelays` or `specificRelays` constrain the operation.
   Never expand them through discovery. For the new API, a supplied empty or
   wholly invalid list should yield zero targets. Cover legacy empty-list
   behavior in compatibility tests before changing defaults. Broadcasts do this.
   Requests with an empty list still go to the bootstrap relays.
2. A supplied request `relaySet` keeps its filter mappings and declared fallback.
3. Use a per-operation policy when supplied, then the configured policy for
   that direction. A policy may use hints as preferences.
4. With direct routing, requests use hints then configured defaults. Broadcasts
   use configured publish destinations. Neither path performs NIP-65 discovery.

Include policy identity, coverage and effective relay mappings in request
coalescing keys alongside filters, lifetime and auth. Identical filters can
represent different routing decisions. Preserve relay-specific pagination.

## Migration

| Phase | Change | Exit criterion |
| --- | --- | --- |
| 1 | Inject request routing and keep the baseline policy | Existing pipeline behavior passes with gossip absent. A fake policy can choose targets without changing `Requests`. |
| 2 | Extract shared relay discovery, associations and ranking | Both strategies can select relays against fixtures without constructing an engine or opening sockets. |
| 3 | Add precomputed and dynamic request policies | Mock relays verify filter splitting, coverage, replanning, cancellation and subscription recovery. |
| 4 | Build direct `BroadcastPipeline` on the pool and auth component | Explicit and default publishing work with neither engine, including signing errors, timeouts, AUTH and pending delivery. |
| 5 | Add optional inbox routing | Disjoint relay sets work with a cold cache. Shared targets receive one initial send. |
| 6 | Add delivery coverage and persistent gossip retries | Partial delivery is visible. Restart retries preserve signed payloads and skip acknowledged targets. |
| 7 | Default to pipelines and deprecate engine selection | Compatibility adapters preserve supported behavior. Publish migration examples and compare performance. |
| 8 | Remove legacy engines in a breaking release | No supported path depends on either engine. Public replacements and removal tests are in place. |

Phases 2–3 and phase 4 can proceed in parallel after the policy boundaries
are agreed. Phase 5 needs the directory and direct publisher. Keep new gossip
behavior in the module throughout migration.

### Pull request breakdown

Each phase is delivered as small pull requests that target `master`. New
behavior stays opt-in until D1. Stack branches at most two deep, and bring
the matching mock-relay tests with each change.

| # | Phase | Branch | Content | Needs |
| --- | --- | --- | --- | --- |
| 01 | Any | `feat/reaction-tags` ([#1026](https://github.com/relaystr/ndk/pull/1026), merged) | `broadcastReaction(event:)` emits author, kind and coordinate tags. `RELAY_SETS` falls back to the bootstrap relays only | None |
| 02 | Any | `feat/reply-tags` ([#1027](https://github.com/relaystr/ndk/pull/1027), merged) | Reply, comment, quote and repost helpers (NIP-10, NIP-18, NIP-22) with [untrusted input](gossip-inbox.md#untrusted-input) limits | 01 |
| A1 | 4 | `feat/pool-publish` ([#1028](https://github.com/relaystr/ndk/pull/1028), merged) | `BroadcastPlan`, `BroadcastRoutingPolicy` with follow-up inputs and a direct policy | None |
| A2 | 4 | `feat/pool-publish` ([#1028](https://github.com/relaystr/ndk/pull/1028), merged) | `PipelineRelayPool` sends `EVENT` and correlates `OK` | None |
| A3 | 4 | `feat/broadcast-pipeline` ([#1029](https://github.com/relaystr/ndk/pull/1029), merged) | Coordinator and collector, including AUTH, timeouts and `NdkBroadcastResponse` updates | A1, A2 |
| A4 | 4 | `feat/broadcast-wiring` ([#1030](https://github.com/relaystr/ndk/pull/1030), merged) | `BroadcastSender` uses the pipeline behind `NdkConfig.useBroadcastPipeline` | A3 |
| A5 | 4 | `feat/broadcast-wiring` ([#1030](https://github.com/relaystr/ndk/pull/1030), merged) | Pool connectivity triggers pending delivery retries | A4 |
| B1 | 2 | `feat/relay-directory` ([#1033](https://github.com/relaystr/ndk/pull/1033), merged) | `RelayDirectory` with evidence priority and cache lookups | None |
| B2 | 2 | `feat/relay-directory` ([#1033](https://github.com/relaystr/ndk/pull/1033), merged) | Bounded, shared, non-recursive discovery | B1 |
| B3 | 2 | `feat/relay-directory` ([#1033](https://github.com/relaystr/ndk/pull/1033), merged) | Ranking and coverage functions with offline fixtures | B1 |
| C1 | 5 | `feat/gossip-routing` ([#1052](https://github.com/relaystr/ndk/pull/1052), open) | Recipient resolution including `P` root authors, inbox routing and target deduplication | A4, B2 |
| C2 | 1 | `feat/gossip-routing` ([#1052](https://github.com/relaystr/ndk/pull/1052), open) | Rename to `RequestRoutingPolicy`, inject it and make coalescing keys policy-aware | None |
| C3 | 3 | `feat/gossip-routing` ([#1052](https://github.com/relaystr/ndk/pull/1052), open) | Precomputed request strategy | B1, C2 |
| C4 | 3 | `feat/gossip-routing` ([#1052](https://github.com/relaystr/ndk/pull/1052), open) | Dynamic request strategy and bounded replanning | B2, B3, C2 |
| C5 | 6 | `feat/gossip-routing` ([#1052](https://github.com/relaystr/ndk/pull/1052), open) | Outcomes per target role and unresolved recipients | C1 |
| C6 | 6 | `feat/gossip-routing` ([#1052](https://github.com/relaystr/ndk/pull/1052), open) | Persistent retries for gossip targets | A5, C5 |
| D1 | 7 | `feat/pipeline-default` | Default to pipelines and deprecate engine selection | A5, C1, C3, C4 |

Inbox delivery for replies and reactions needs 01, 02, A1–A4, B1, B2 and C1.
The request policies can follow independently. Phase 8 waits for a breaking
release.

### Compatibility and removal

| Existing choice | Migration path |
| --- | --- |
| `NdkEngine.JIT` | Dynamic routing |
| `NdkEngine.RELAY_SETS` | Precomputed mappings when supplied, existing default routing otherwise, plus compatible broadcast targeting |
| `relaySet` | Keep as a reusable routing input independent of engine lifetime |
| `explicitRelays` and `specificRelays` | Keep as caller-defined destinations |
| `useRequestPipeline` | Retire the switch after the pipeline is the only supported request path |

Keep legacy defaults during the transition. Making gossip opt-in for existing
apps is a separate breaking decision. Document intentional corrections such
as duplicate sends and unintended list fanout in the migration guide.

Before removing engines, audit exported types, the fallback when a required
auth account cannot sign, public relay access, relay-set calculation, reconnect
listeners, pending delivery and shutdown. Test startup through disposal with
no legacy engine instantiated. Retire `RelayManager` separately if remaining
features still use it.

Run the same mock-relay fixtures against comparable legacy and pipeline paths
during migration. Compare destinations, filter contents, auth identities,
terminal outcomes, latency and connection counts. Keep pipeline-only regression
tests after removing legacy adapters.
