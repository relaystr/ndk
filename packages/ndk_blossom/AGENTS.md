# ndk_blossom — agent guide

Blossom (BUD-*) implementation for NDK (`packages/ndk_blossom`). This is
**library development**: the package depends only on `ndk_core` and is consumed
by `ndk`, which implements its ports and re-exports its public API. Read
[`plan/architecture.md`](plan/architecture.md) before touching structure — it is
the source of truth for layers, ports/adapters and the dependency rule.
When implementing a feature look at the BUD docs at https://github.com/hzrd149/blossom


## Never crash

NDK is infrastructure embedded in apps that move user files in real time; a
crash caused by a hostile Blossom server takes the host app down with it.
**Crash-safety outranks feature work**: never ship a feature through a crash
path, and fix a crash before building on top of it.

- **No unchecked null/cast landmines:** no `!` (bang) outside proven-safe test
  code, no unchecked `as` casts on external data, no
  `UnimplementedError`/`todo()` reachable from the public API.
- **Errors are explicit:** failures surface as a typed
  `Blossom*Exception` (see `domain_layer/usecases/files/blossom_exceptions.dart`)
  or a stream `addError` — never swallow and never die.
- **All external data is hostile** (HTTP status/headers, redirects, `BUD-*`
  JSON, range responses, advertised content lengths, file-system IO): validate
  response status and range semantics before trusting bytes. For a full-blob
  response, verify its body against the requested `sha256`. For range responses
  from `_chunkedBlobStream`, validate each response as the requested range;
  don't compare an individual partial body's hash with the complete blob's
  `sha256`. Verify the assembled blob against that `sha256` before trusting it
  as complete. Bound every collection, cap sizes, enforce timeouts, and tolerate
  missing/unknown fields.
- **Prove it:** every crash fix lands with a regression test against the mock
  server in `test/mocks/mock_blossom_server.dart`; malformed-response and
  bad-hash paths stay green as the adapter grows.

## Architecture

```
lib/ndk_blossom.dart                     public barrel
  domain_layer/
    entities/                            value types, progress and strategy models
    repositories/blossom_ports.dart      ports the host (ndk) implements
    repositories/blossom.dart            port interface for the server adapter
    usecases/files/                      Blossom, Files, BlossomUserServerList, exceptions
  data_layer/
    repositories/blossom/blossom_impl.dart   BlossomRepository adapter (HTTP, BUD-*)
    io/                                  conditional file access (native / web / stub)
  config/blossom_config.dart
```

- Full rules: [`plan/architecture.md`](plan/architecture.md), especially §3 for
  the dependency rule.
- The package **must not depend on `ndk`** — that would be a cycle. Host
  capabilities (accounts, queries, broadcast) arrive through the ports in
  `domain_layer/repositories/blossom_ports.dart`.
- Keep protocol (BUD endpoints, HTTP wiring, hashing) in `data_layer`; keep
  policy (auth planning, server resolution) in `domain_layer/usecases`.
- Platform file access goes through `data_layer/io/`'s conditional imports; the
  domain never branches on `dart.library.*`.
- SHA256 is load-bearing: content addressing and server-side verification
  depend on it. Don't optimise it away without tests and a benchmark.

## Quality gates

- `dart format --set-exit-if-changed .` clean.
- `dart analyze --fatal-infos --fatal-warnings` clean (`analysis_options.yaml`
  uses `lints/recommended`).
- `dart test test` green. Tests use the in-process shelf mock server
  (`test/mocks/mock_blossom_server.dart`) — no live network. New or changed
  behaviour ships with meaningful tests; aim ≥85% on touched code.
- Public API changes update the exports in `lib/ndk_blossom.dart` and the `ndk`
  re-export.

## Comments

- **No comments in code.** If a comment is needed, the code is not good enough
  or the architecture needs to change — fix that instead.
- **No hotfix/TODO/FIXME/dated comments** — they go stale immediately. Open an
  issue and delete the comment.
- The only permitted comments are `///` dartdoc on public API; document the
  contract, never the how.

## Markdown

- Agents must **not create or edit markdown (`.md`) files unless the user
  explicitly asks for it** — no new docs, no `README`/`CHANGELOG` edits on the
  side. Deliver code, tests and config by default.
