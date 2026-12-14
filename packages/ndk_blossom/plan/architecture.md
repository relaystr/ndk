# ndk_blossom — Target Architecture


`ndk_blossom` implements [Blossom](https://github.com/hzrd149/blossom) (BUD-*)
file storage for NDK: upload, download, list, mirror and delete blobs, plus the
high-level `Files` use case and the kind `10063` user server list. It depends
only on `ndk_core`; `ndk` depends on it, implements its host ports, and
re-exports its public API. The package has no composition root of its own — the
host (`ndk`) wires it up.

## 1. Overview

```
        ┌───────────────────────────────────────────────────────────┐
        │ lib/ndk_blossom.dart        public barrel / API surface    │  L3
        └──────────────────────────┬────────────────────────────────┘
        ┌──────────────────────────▼────────────────────────────────┐
        │ lib/domain_layer/           entities (value types),        │  L1
        │                             ports (interfaces),            │
        │                             usecases/files/ (business)     │
        └──────────────────────────┬────────────────────────────────┘
        ┌──────────────────────────▼────────────────────────────────┐
        │ lib/data_layer/             BlossomRepository adapter      │  L2
        │                             (HTTP, BUD-*) + conditional    │
        │                             file IO (native / web / stub)  │
        └──────────────────────────┬────────────────────────────────┘
        ┌──────────────────────────▼────────────────────────────────┐
        │ lib/config/                 compile-time constants         │  L0
        └───────────────────────────────────────────────────────────┘
```

Dependencies point **downward only**. The domain knows only its ports;
`data_layer` implements them and is the only layer allowed to do I/O.

## 2. Directory layout

```
lib/
  ndk_blossom.dart            # public barrel
  domain_layer/
    entities/                 # value types: blobs, auth, strategies, progress, NdkFile
    repositories/
      blossom.dart            # port: BlossomRepository (the server adapter contract)
      blossom_ports.dart      # ports the host implements: BlossomAccounts/Requests/Broadcast
    usecases/files/
      blossom.dart            # low-level use case: auth planning + server resolution
      files.dart              # high-level use case over Blossom
      blossom_user_server_list.dart   # kind 10063 read/write
      blossom_exceptions.dart # typed failures
  data_layer/
    repositories/blossom/
      blossom_impl.dart       # BlossomRepository adapter (HTTP, BUD-*, auth retry)
    io/                       # conditional file access (native / web / stub)
  config/
    blossom_config.dart       # compile-time constants (e.g. auth expiry)
```

`test/` mirrors `lib/` by layer (`test/usecases/`, `test/data_layer/`,
`test/entities/`) with an in-process mock server and fakes in `test/mocks/`.

## 3. The dependency rule (enforcement)

- Imports may only point **toward the core**: `data_layer → domain_layer →
  config`; the barrel `ndk_blossom.dart` may reference the whole tree.
- **Forbidden:** `domain_layer` importing `data_layer` or any third-party I/O
  package; `data_layer` importing `domain_layer` types other than through the
  port interfaces.
- **The package must never depend on `ndk`.** Host capabilities (accounts,
  relay queries, broadcast) arrive only through
  `domain_layer/repositories/blossom_ports.dart`; needing anything else from the
  host is an architecture change — discuss it before coding.
- `dart:io` / `dart:js_interop` must not leak past `data_layer/io/`.
- Enforcement: `analysis_options.yaml` (`lints/recommended`); layer crossings are
  a blocking review-checklist item.

## 4. Ports and adapters

Ports live in `domain_layer/repositories/`; adapters in `data_layer/` or are
injected by the host.

| Port (domain) | Adapter (data / injected) |
| --- | --- |
| `BlossomRepository` (`repositories/blossom.dart`) | `BlossomRepositoryImpl` via `data_layer/repositories/blossom/` and `ndk_core`'s HTTP data source |
| `BlossomAccounts`, `BlossomRequests`, `BlossomBroadcast` (`repositories/blossom_ports.dart`) | implemented by `ndk` (see `packages/ndk/lib/domain_layer/usecases/files/blossom_adapters.dart`) |
| `EventSigner` / `LocalEventSignerFactory` (from `ndk_core`) | supplied to `Blossom` by the host; signs the kind `24242` auth events |
| File access (`data_layer/io/file_io.dart`, `FileIO` / `createFileIO`) | the platform-specific implementation chosen by conditional import |

Rules: ports expose only domain types; the adapter translates HTTP/BUD payloads
into entities; no adapter is constructed inside `domain_layer`.

## 5. State management

The package is stateless and re-entrant: use cases hold no mutable state between
calls.

- Ongoing work is modelled as typed **streams**: `BlobUploadProgress` for uploads
  (hashing -> sending -> mirroring) and `FileHashProgress` for chunked hashing.
- Every call carries its own `AuthPolicy`; `Blossom` resolves an authorization
  *plan* per operation rather than caching identity state.
- No global singletons; the host owns instances and their lifecycle.

## 6. Concurrency & platform boundaries

- Async everywhere; file reads and uploads are chunked/streamed so a large blob
  is never fully buffered in memory (`dataStreamFactory` may be called more than
  once).
- Platform code is isolated in `data_layer/io/` behind conditional imports
  (`file_io_stub.dart` / `file_io_native.dart` / `file_io_web.dart`); the domain
  never branches on `dart.library.*`.
- SHA256 is computed locally and is load-bearing for content addressing; treat
  the hashing path as performance-critical and benchmark changes.


## 8. Testing strategy

- Unit tests mirror `lib/` by layer; no live network.
- `data` adapter: the in-process shelf mock server
  (`test/mocks/mock_blossom_server.dart`) and `test/mocks/mock_event_verifier.dart`.
- `usecases/files`: auth planning (policy, handler, forwarding) tested in
  isolation; `files_test.dart` exercises the high-level facade.
- `entities`: NIP-94 / authorization vectors.
- Quality gate: `dart analyze` clean, tests green, coverage tracked by
  `codecov.yml`.

## 9. Config & secrets

- `config/` holds **compile-time constants only** (e.g. `BLOSSOM_AUTH_EXPIRATION`;
  the event kinds `24242`, `1984`, `10063` live on `Blossom`). No I/O.
- The package ships **no secrets and no keys**. Signers and the logged-in
  account are injected through the host ports; authorization events are signed
  on demand and never persisted.
