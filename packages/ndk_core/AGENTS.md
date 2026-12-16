# ndk_core — agent guide

Pure-Dart Nostr engine (`packages/ndk_core`). This is **library development**,
not an app: `ndk` depends on it and re-exports its public types. Read
[`plan/architecture.md`](plan/architecture.md) before touching structure — it is
the source of truth for layers, ports/adapters and the dependency rule.

## Never crash

NDK is infrastructure embedded in apps that send and receive messages in real
time; a crash caused by hostile relay data takes the host app down with it.
**Crash-safety outranks feature work**: never ship a feature through a crash
path, and fix a crash before building on top of it.

- **No unchecked null/cast landmines:** no `!` (bang) outside proven-safe test
  code, no `late` fields that can stay uninitialised, no unchecked `as` casts on
  external data, no `UnimplementedError`/`todo()` reachable from the public API.
- **Errors are explicit:** domain/data failures surface as typed exceptions or a
  sealed `Result` carried across the use-case boundary; streams report errors via
  `addError` — never swallow and never die. An unfinished feature is disabled
  behind a config flag, not shipped half-wired.
- **All external data is hostile** (relay `EVENT`/`NOTICE`/`CLOSED`/`AUTH`
  frames, NIP-11 JSON, NIP-19/NIP-44 payloads, cache contents): null-check every
  field, bound every collection, cap string/list sizes, enforce timeouts,
  tolerate schema drift (unknown fields, missing fields, empty content,
  truncated frames).
- **Prove it:** every crash fix lands with a regression test, and
  malformed/truncated/oversized-payload suites (e.g.
  `test/data_layer/hostile_payloads_test.dart`) stay green as the data layer
  grows.

## Architecture

Short version — dependencies point **downward only**:

```
ndk_core.dart (public barrel)
  -> data_layer/     DTOs, mappers, data sources, port implementations (adapters)
  -> domain_layer/   entities (value types), ports (interfaces), use cases
  -> shared/ + config/ + src/   primitives, constants, vendored websocket client
```

- Full rules: [`plan/architecture.md`](plan/architecture.md), especially §3 for
  the dependency rule and known drift.
- Put new code in the **lowest layer that fits**. `domain_layer` depends on
  ports, never on concrete implementations.
- `domain_layer` and `shared/` must not import `data_layer` or I/O packages;
  `data_layer` is the only layer allowed to. No horizontal imports — needing one
  is an architecture change: discuss it before coding.
- The layer graph must stay acyclic. `test/architecture_test.dart` enforces
  the layer order and the absence of cycles (see Quality gates).

## Quality gates

- `dart format --set-exit-if-changed .` clean.
- `dart analyze --fatal-infos --fatal-warnings` clean (or `melos run analyze`).
- `dart test test` green (or `melos run test:dart`). New or changed behaviour
  ships with meaningful tests, not coverage padding; aim ≥85% on touched code.
- **Dependency rule and no cycles:** `test/architecture_test.dart` (part of
  `dart test test` and the `core-tests` CI job) fails on an import that points
  up a layer, on an I/O package imported from `domain_layer`, and on an import
  cycle. Layer order, lowest first: `shared/` + `config/` + `src/`,
  `domain_layer/entities`, `domain_layer/repositories`, `domain_layer/usecases`,
  `data_layer/`, `ndk_core.dart` (see `plan/architecture.md` §3).
  - The allowlists at the top of the test are the known drift. Never add an
    entry to make a change pass: fix the import, or discuss the architecture
    change first.
  - When a change removes a violation, the test fails with "fixed, remove them
    from the allowlist in this test": delete the entry in the same change.
- Public API changes update the exports in `lib/ndk_core.dart` and the `ndk`
  re-export.

## Comments

- **No comments in code.** If a comment is needed, the code is not good enough
  or the architecture needs to change — fix that instead.
- comments are only allowed as public API
- **No hotfix/TODO/FIXME/dated comments** — they go stale immediately. Open an
  issue and delete the comment.
- The only permitted comments are `///` dartdoc on public API (required by
  `CONTRIBUTING.md`); document the contract, never the how.

## Markdown

- Agents must **not create or edit markdown (`.md`) files unless the user
  explicitly asks for it** — no new docs, no `README`/`CHANGELOG`/plan edits on
  the side. Deliver code, tests and config by default.
