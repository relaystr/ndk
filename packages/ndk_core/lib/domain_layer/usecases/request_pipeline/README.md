# Request pipeline (new architecture, stream-based implementation)

This directory contains the stream-based implementation of the planned request
architecture described in `packages/ndk_core/plan/`.

## Components

- Pipeline domain entities live in `domain_layer/entities/request_pipeline/`:
  request descriptors, event provenance, completion contracts, execution plans,
  coordinator results, directives, planning/collector stream events and traces.
  Repository ports (`PipelineFrameSink`, `RequestCacheReader`) live in
  `domain_layer/repositories/request_pipeline/`, and transport-facing state
  models (`PipelineRelayRequest`, `PipelineRelayConnection`) live in
  `data_layer/models/request_pipeline/`.
- `cache_stage.dart`: streams local cache hits plus one `CacheLookupCompletedEvent`
  to routing (no network I/O). `lookup()` is a convenience wrapper.
- `routing_policy.dart`: asynchronous, stream-first planner. `route()` consumes a
  stream of initial/replan triggers and emits `PlanProduced`/`PlanNotProduced`.
  `SimpleRoutingPolicy` provides baseline target selection
  (explicit > relaySet > hinted > defaults) and attaches completion contracts.
- `request_coordinator.dart`: interface for executors that emit indexed
  coordinator results correlated to `planVersion + i/N` and perform teardown on
  collector directive. No completion logic.
- `pipeline_connection_pool.dart`: standalone, pipeline-owned relay pool. It
  creates and owns its own transports, installs one listener per connection,
  sends real NIP-01 `REQ`/`CLOSE` frames, routes `EVENT`/`EOSE`/`CLOSED`/`NOTICE`
  by wire id, replays open subscriptions on reconnect, and fails REQs left
  behind when a connection never comes back. It never calls `RelayManager`.
- `pipeline_auth.dart`: standalone NIP-42 component. It owns challenges,
  consent, pending AUTH OKs and authenticated-connection state. It exposes
  explicit methods/events to the coordinator and sends AUTH frames through an
  injected callback; it has no `RelayManager` dependency.
- `pipeline_coordinator.dart`: real websocket coordinator built directly on
  `PipelineRelayPool` and `PipelineAuth`. It selects the initial connection via
  auth policy, sends indexed REQs, retries `auth-required` CLOSED through the
  auth component, and reports relay outcomes as indexed `CoordinatorResult`s.
  Completion stays entirely with the collector.
- `collector.dart`: **single source of truth for request completion/stream
  closing**. It is a stream state machine: plan/result/cancel/timeout inputs are
  enqueued, and deliveries, coordinator directives, `ReplanRequested` events,
  and the single terminal event are emitted on `outputs`.
- `dedup_cache.dart`: per-request delivery gate with provenance and optional
  re-emit-on-additional-source behavior.
- `request_pipeline.dart`: wires every stage together with streams and exposes
  the user stream plus `plans`, `coordinatorResults`, `directives`,
  `replanRequests`, and `terminals` streams on `PipelineHandle`.

## Key semantics implemented

- The whole request construct is asynchronous: cache lookup, routing, replans,
  hook evaluation, coordinator directives, and terminal delivery all flow
  through typed streams. A policy may await routing data before emitting plans.
- Every plan declares `N` and explicit indexing `1..N`; coordinator results are
  tagged with `planVersion + subrequestIndex/subrequestTotal`.
- Routing policy defines "done" (completion contract: per-hook-type done
  policies + overall criteria). Collector checks it and is the sole emitter of
  terminal close.
- Fully accounted plan with a non-complete hook outcome (e.g. `5/5` but `onErr`
  non-complete per policy) emits `ReplanRequested` back into the routing stream.
  The collector keeps the request open until a follow-up plan resolves the
  obligation (stack-like) or an explicit terminal path fires.
- Stream close/cancel routes through the collector terminal path and triggers
  coordinator teardown, which sends `CLOSE` for any wire REQ the relay has not
  already ended.

## Wiring into `NDK`

`NdkConfig.useRequestPipeline` (off by default) builds an independent
`PipelineRelayPool` + `PipelineAuth` pair from the configured websocket factory
and installs `PipelineRequestRunner` in `Requests`. The owner of these is
`Initialization`, which closes them on dispose; `RelayManager` keeps the plain
factory and is not consulted by any pipeline request. `query`/`subscription`
keep their public
API; the runner translates to `RequestDescriptor`, keeps verification,
persistence, visibility filtering, fetched ranges, timeout callbacks and
relay outcomes, and registers handles so `closeSubscription`/user stream cancel
cancel real wire REQs. The legacy engines remain the default until parity is
proven.

## Status / remaining gaps

- `SimpleRoutingPolicy` emits `PlanNotProduced` for replan triggers, so fully
  accounted non-complete obligations stay open until a richer policy supplies a
  follow-up plan or the request times out/cancels.
- NIP-77 negotiation, full JIT/NIP-65 coverage and per-hook control-flow beyond
  complete/non-complete are not implemented.
- Cache hits are delivered and deduplicated, but the baseline policy still plans
  network work for the original filters; cache-satisfied filter narrowing is not
  ported yet.
