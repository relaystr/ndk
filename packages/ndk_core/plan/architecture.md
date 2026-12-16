# ndk_core — Target Architecture


`ndk_core` is the pure-Dart Nostr engine: transport, NIP-42 auth, request
orchestration and the shared NIP primitives. `ndk` depends on it, provides the
developer facade, and re-exports its public types.

## 1. Overview

```
        ┌────────────────────────────────────────────────────────┐
        │ lib/ndk_core.dart   public barrel / API surface        │  L3
        │                     (only place allowed to re-export   │
        │                      across every layer)               │
        └───────────────────────┬────────────────────────────────┘
        ┌───────────────────────▼────────────────────────────────┐
        │ lib/data_layer/   DTOs + mappers, data sources,        │  L2
        │                   port implementations (adapters):     │
        │                   websocket + http + bip340 signer/    │
        │                   verifier + pipeline coordinator      │
        └───────────────────────┬────────────────────────────────┘
        ┌───────────────────────▼────────────────────────────────┐
        │ lib/domain_layer/ entities (value types), ports        │  L1
        │                   (interfaces), use cases:             │
        │                   RelayManager, engines, NIP-42,       │
        │                   request_pipeline                     │
        └───────────────────────┬────────────────────────────────┘
        ┌───────────────────────▼────────────────────────────────┐
        │ lib/shared/ + lib/config/ + lib/src/                   │  L0
        │   stateless NIP primitives, logger, helpers, isolates, │
        │   compile-time constants, vendored websocket client    │
        └────────────────────────────────────────────────────────┘
```

Dependencies point **downward only**. Lower layers know nothing about higher
ones; `data_layer` implements interfaces declared in `domain_layer`.

## 2. Directory layout

```
lib/
  ndk_core.dart              # public barrel — the surface the ndk package re-exports
  config/                    # compile-time constants: bootstrap relays, timeouts, rx
  domain_layer/
    entities/                # immutable value types (Nip01Event, Filter, Relay, ...)
    entities/request_pipeline/ # pipeline value types (plans, results, terminals)
    repositories/            # ports: abstract contracts the outside must satisfy
    usecases/                # orchestration: relay_manager, engines/, nip42/, request_pipeline/
  data_layer/
    models/                  # DTOs + wire <-> domain mappers
    data_sources/            # thin wrappers over sockets / http
    repositories/            # port implementations (adapters)
  shared/                    # L0 primitives: nips/, logger/, helpers/, isolates/, decode_nostr_msg/
  src/web_socket_client/     # vendored upstream client (frozen; sync from UPSTREAM.md only)
```

`test/` mirrors `lib/` by layer (`test/request_pipeline/`, `test/nips/`, ...).

## 3. The dependency rule (enforcement)

- Imports may only point **toward the core**: `data_layer → domain_layer →
  shared/config`. `ndk_core.dart` is the sole exception that may reference the
  whole tree.
- **Forbidden:** `domain_layer` and `shared` importing `data_layer`; `domain`
  importing I/O packages (`dart:io` networking, `package:web`,
  `web_socket_channel`, `http`, `rxdart` beyond stream primitives); `entities`
  importing anything but `dart:core`/`meta` and sibling value types. `config`
  holds constants only.
- `data_layer` is the only layer allowed to import third-party I/O packages;
  it depends on `domain` ports, never the reverse.
- Composition happens **outside** the library (the `ndk` package) or in
  `ndk_core.dart`; use cases receive ports via constructor injection.
- Enforcement: `test/architecture_test.dart`, run by `dart test` and the
  `core-tests` CI job. It ranks `shared`/`config`/`src` <
  `domain_layer/entities` < `domain_layer/repositories` <
  `domain_layer/usecases` < `data_layer` < `ndk_core.dart`, and fails on an
  import that points up that order, on an I/O package (`dart:io`,
  `package:web`, `web_socket_channel`, `http`) imported from `domain_layer`,
  and on an import cycle.
- Known drift: the violations that predate the test are allowlisted at its
  top. A new violation fails the test, and so does a listed one that is gone,
  so the list only shrinks. The `entities` import rule and the `rxdart` limit
  above are not checked yet.


## 4. Ports and adapters

Ports live in `domain_layer/repositories/`; adapters in `data_layer/`.

| Port (domain) | Adapter (data / injected) |
| --- | --- |
| `EventSigner` / `LocalEventSignerFactory` | `Bip340EventSigner` (local); remote signers supplied by `ndk` |
| `EventVerifier` | `Bip340EventVerifier` (building blocks in `shared/nips/nip01`) |
| `NostrTransport` / `NostrTransportFactory` | `WebsocketNostrTransport` (public `web_socket_channel`), `WebsocketClientNostrTransport` (vendored client) |
| `RelayInfoRepo` | `RelayInfoHttpRepoImpl` via `data_sources/http_request.dart` |
| `PipelineFrameSink`, `RequestCacheReader` | pipeline coordinator + cache manager injected by the host |

Rules: ports expose only `domain` types; adapters translate wire formats in
`data/models`; no adapter is constructed inside `domain_layer`.

## 5. State management

`ndk_core` is UI-agnostic and has no state framework dependency.


- Entities are immutable value types; mutation happens only inside use cases.
- Ongoing work is modelled as typed **streams** (RxDart where a replay/buffer
  is needed): requests expose a user stream plus telemetry streams
  (`plans`, `coordinatorResults`, `directives`, `replanRequests`, `terminals`).
- `Collector` is the single source of truth for request completion; only it
  emits coordinator directives and the terminal event. Cache, routing and
  dedup stages are cancel-safe and disposable.
- Lifecycle is explicit: `destroy()`/`dispose()` closes transports, sinks and
  timers. No global singletons.

## 6. Concurrency & platform boundaries

- Async everywhere: no blocking I/O on the isolate that drives streams.
- Heavy CPU work (event serialization/verification batches) crosses to
  isolates behind `shared/isolates/isolate_manager.dart`'s conditional export
  (`_stub` / `_io`), so web builds stay compilable.
- Platform code is isolated in `data_layer`/`shared/isolates` behind
  conditional imports; the domain never branches on `dart.library.*`.
- `src/web_socket_client/` is vendored third-party code. Treat as frozen;

## 7. Data flow example

A query (pipeline path):

```
caller (ndk)
  -> RequestDescriptor
  -> CacheStage          cache hits + CacheLookupCompleted
  -> RoutingPolicy       PlanningInput -> ExecutionPlan (N targets)
  -> Collector           awaits results against the completion contract
  -> PipelineCoordinator sends indexed REQ frames
  -> PipelineRelayPool   owns connections, AUTH, reconnects, CLOSE
  -> NostrTransport      websocket -> relay
  <- EVENT / EOSE / CLOSED -> decode -> CoordinatorResult(planVersion, i/N)
  <- Collector           dedup -> user stream; terminal closes + tears down
```

Legacy path (`useRequestPipeline: false`) stays behind `Engine`/`RelayManager`
with the same public `query`/`broadcast` surface until pipeline parity is
proven.

## 8. Testing strategy

- Unit tests mirror `lib/` by layer; no live network in unit tests.
- `domain` use cases: fakes for every port (no I/O packages imported).
- `data` adapters: mocktail/mockito fakes for `WebSocketChannel`/`http`; mock
  servers only for integration-style tests.
- Pipeline: each stage (`CacheStage`, `RoutingPolicy`, `Collector`,
  `DedupCache`, `PipelineCoordinator`, `PipelineRelayPool`) tested in isolation
  as a state machine, plus a wiring test for `RequestPipeline`.
- `shared/nips`: spec-derived vectors (BIP-340, NIP-04/19/44/77) committed as
  fixtures.
- Quality gate: `dart analyze` clean, tests green, coverage tracked by
  `codecov.yml`; `test/architecture_test.dart` guards the dependency rule
  (§3).

## 9. Config & secrets

- `config/` holds **compile-time constants only** (bootstrap relays, timeouts,
  rx buffer sizes, logger defaults). No environment branching, no I/O.
- `ndk_core` ships **no secrets and no keys**. Private keys, signers, auth
  callbacks and cache backends are injected by the consumer through ports.
- Runtime-tunable values (relay sets, timeouts, log level) travel through
  constructor config in the `ndk` package, not via globals.
