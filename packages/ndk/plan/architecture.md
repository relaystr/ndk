# ndk — Target Architecture


`ndk` is the developer facade of NDK: it composes the pure-Dart engine
(`ndk_core`), the feature packages (`ndk_blossom`, `ndk_cashu`) and the storage,
signer and verifier adapters a host injects, into a single `Ndk` object. Host
apps import `package:ndk/ndk.dart` (and `entities.dart`) and nothing else.

## 1. Overview

```
        ┌───────────────────────────────────────────────────────────┐
        │ lib/ndk.dart                public barrel / API surface    │  L4
        │ lib/entities.dart           re-exports core + feature types│
        └──────────────────────────┬────────────────────────────────┘
        ┌──────────────────────────▼────────────────────────────────┐
        │ lib/presentation_layer/     Ndk facade, NdkConfig,         │  L3
        │                             Initialization (composition)   │
        └──────────────────────────┬────────────────────────────────┘
        ┌──────────────────────────▼────────────────────────────────┐
        │ lib/domain_layer/           entities (value types),        │  L1
        │                             ports (interfaces),            │
        │                             usecases/<feature>             │
        └──────────────────────────┬────────────────────────────────┘
        ┌──────────────────────────▼────────────────────────────────┐
        │ lib/data_layer/             adapters implementing ports:   │  L2
        │                             cache, signers, verifiers,     │
        │                             wallets, http (LNURL/NIP-05)   │
        └──────────────────────────┬────────────────────────────────┘
        ┌──────────────────────────▼────────────────────────────────┐
        │ lib/shared/ + lib/config/ + lib/src/                       │  L0
        │   internal NIP helpers, event filters, defaults, version   │
        └───────────────────────────────────────────────────────────┘
```

Dependencies point **downward only**. `presentation_layer` may also import
`domain_layer` directly (skip-level downward); `data_layer` implements
interfaces declared in `domain_layer`.

## 2. Directory layout

```
lib/
  ndk.dart                   # public barrel: Ndk + re-exports of core/feature types
  entities.dart              # entity-only barrel (`import ... as ndk_entities`)
  presentation_layer/
    ndk.dart                 # the Ndk facade (one accessor per use case)
    ndk_config.dart          # NdkConfig: injected deps + runtime tuning
    init.dart                # Initialization: the composition root that wires everything
  domain_layer/
    entities/                # immutable value types owned by the facade
    repositories/            # ports: CacheManager + per-store contracts, LNURL, NIP-05, wallets
    usecases/                # business logic, one folder per feature
  data_layer/
    models/                  # DTOs + wire <-> domain mappers (e.g. NIP-05)
    data_sources/            # thin wrappers over sockets / http
    repositories/            # port implementations: MemCacheManager, signers, verifiers, wallets, http
  shared/                    # internal primitives: nips/, event_filters/, bloom_filter/, net/, helpers/
  config/                    # compile-time defaults (broadcast, metadata, NIP-05/85, user agent, relay list)
  src/                       # generated version, Rust bridge entry (rust_lib.dart)
```

`test/` mirrors `lib/` by layer (`test/usecases/`, `test/data_layer/`,
`test/entities/`, `test/nips/`), plus end-to-end suites (`test/scenarios/`,
`test/timeouts/`) and shared fakes (`test/mocks/`). A companion crate lives in
`rust/` (see Concurrency & platform boundaries).

## 3. The dependency rule (enforcement)

- Imports may only point **toward the core**: `presentation_layer →
  data_layer → domain_layer → shared/config/src`, with `presentation_layer`
  also allowed to reach `domain_layer` directly.
- **Forbidden:** `domain_layer` importing `data_layer` or `presentation_layer`;
  `data_layer` importing `presentation_layer`; a layer other than `data_layer`
  importing third-party I/O packages (`http`, `web`, Rust bridge internals).
  - Known drift: `usecases/bunkers/` imports
    `data_layer/repositories/signers/nip46_event_signer.dart`. The signer should
    move behind a port before new code depends on it.
- Composition happens only in `presentation_layer/init.dart` (or the host); use
  cases receive collaborators via constructor injection and never construct
  adapters themselves.
- `shared/` is internal primitives only — no third-party I/O packages. Pure
  functions over `entities` are explicitly allowed (per the architecture ADR).
- Enforcement: `analysis_options.yaml` (`flutter_lints`). There is **no lakos
  cycle gate yet** (unlike `ndk_core`); treat layer crossings as a blocking
  review-checklist item.

## 4. Ports and adapters

Primary ports live in `domain_layer/repositories/`; adapters in `data_layer/`
or are injected by the host.

| Port (domain) | Adapter (data / injected) |
| --- | --- |
| `CacheManager` (+ `EventStore`, `MetadataStore`, `ContactListStore`, `UserRelayListStore`, `RelaySetStore`, `EventDeliveryStore`, `DecryptedEventPayloadStore`, `Nip05Store`, `CashuStore`) | `MemCacheManager`; host supplies ObjectBox / Sembast / Drift / SQLite |
| `WalletsRepo` | `MemWalletsRepo`; host supplies a persistent implementation |
| `LnurlTransport` | `LnurlHttpImpl` via `data_sources/` |
| `Nip05Repo` | `Nip05HttpImpl` via `data_sources/` |
| `EventSigner` / `LocalEventSignerFactory`, `EventVerifier` (ports from `ndk_core`) | `Bip340EventSigner`/`Verifier` (core), `RustEventVerifier` / `QsRustEventVerifier`, `Nip46EventSigner`, `QsRustEventSigner` |
| Feature-host ports: Blossom `Accounts`/`Requests`/`Broadcast`, Cashu `Requests` | adapters in `usecases/files/blossom_adapters.dart` and `usecases/cashu/cashu_adapters.dart` present the facade's use cases to the feature packages |

Rules: ports expose only `domain` types; adapters translate wire formats in
`data/models`; no adapter is constructed inside `domain_layer`.

## 5. State management

`ndk` is UI-agnostic and has no state framework dependency.

- `GlobalState` (from `ndk_core`) holds per-instance request/broadcast/relay
  state. **No global singletons**; each `Ndk` owns its graph avoid global state where possible.
- Entities are immutable value types; mutation happens only inside use cases.
- Ongoing work is modelled as typed **streams**: query/subscription responses,
  upload progress (`BlobUploadProgress`), connectivity, wallet notifications.
  RxDart where a replay/buffer is needed.
- `Accounts` owns login state; `Requests` owns subscriptions. `Ndk.destroy()`
  tears the whole graph down (transports, subscriptions, wallets, accounts).
- `NdkEngine.RELAY_SETS | JIT` and the `useRequestPipeline` flag switch
  execution strategy behind the same facade API; use cases must not branch on
  which engine is active.

## 6. Concurrency & platform boundaries

- Async everywhere: no blocking I/O on the isolate that drives streams.
- Heavy CPU work (event signing/verification, SHA256) crosses to isolates or
  the Rust bridge behind conditional imports
  (`*_native.dart` / `*_stub.dart` for verifiers and signers), so web builds
  stay compilable.
- The Rust code lives in `rust/`, is wired through `lib/src/rust_lib.dart` and
  `hook/build.dart`, and is built with `melos run build`.
- Platform differences stay in `data_layer` / conditional imports; the domain
  never branches on `dart.library.*`.



## 8. Testing strategy

- Unit tests mirror `lib/` by layer; no live network in unit tests.
- `domain` use cases: fakes for every port (cache stores, requests, broadcast).
- `data` adapters: mocktail/mockito fakes for HTTP and sockets; in-memory
  backends for the cache contract (`ndk_cache_manager_test_suite`).
- Facade: scenario tests under `test/scenarios/` exercise query/broadcast wiring
  end to end; `test/timeouts/` pins the timeout behaviour.
- Quality gate: `dart analyze` clean, tests green, coverage tracked by
  `codecov.yml`.

## 9. Config & secrets

- `config/` holds **compile-time defaults only** (broadcast, metadata, NIP-05/85,
  user agent, relay list). No environment branching, no I/O.
- `NdkConfig` carries the host-injected dependencies (`eventVerifier`, `cache`,
  `walletsRepo`, `eventSignerFactory`, `authHandler`) and runtime tuning
  (timeouts, log level, websocket knobs, engine selection).
- `ndk` ships **no secrets and no keys**. Private keys, signers and auth
  callbacks are supplied by the consumer, never persisted by the facade.
