# ndk — agent guide

The developer facade of NDK (`packages/ndk`). This is **library development**,
not an app: `ndk` depends on `ndk_core`, and other features, wires them together in `presentation_layer/`, and re-exports the
public types from `lib/ndk.dart`. Host apps import `package:ndk/ndk.dart` and
touch nothing else.

Read [`plan/architecture.md`](plan/architecture.md) before touching structure — it
is the source of truth for layers, ports/adapters and the dependency rule.

Read the respective nip https://github.com/nostr-protocol/nips when implementing a new nostr feature


## Never crash

NDK is infrastructure embedded in apps that send and receive messages in real
time; a crash caused by hostile relay or use-case data takes the host app down
with it. **Crash-safety outranks feature work**: never ship a feature through a
crash path, and fix a crash before building on top of it.

- **No unchecked null/cast landmines:** no `!` (bang) outside proven-safe test
  code, no `late` fields that can stay uninitialised, no unchecked `as` casts on
  external data, no `UnimplementedError`/`todo()` reachable from the public API.
- **Errors are explicit:** use-case failures surface as typed exceptions or a
  sealed `Result`; streams report errors via `addError` — never swallow and
  never die. An unfinished feature is disabled behind a config flag, not
  shipped half-wired.
- **All external data is hostile** (relay frames forwarded by `ndk_core`, cache
  and wallet records, signer/bunker `NIP-46` JSON, `NIP-47`/NIP-57 wallet
  payloads, Rust-bridge results, decrypted payloads): null-check every field,
  bound every collection, cap string/list sizes, enforce timeouts, tolerate
  schema drift (unknown fields, missing fields, empty content, truncated
  frames).
- **Prove it:** every crash fix lands with a regression test; the
  malformed/truncated/oversized-payload and timeout suites (`test/timeouts/`,
  `test/nips/`) stay green as the facade grows.

## Architecture

Dependencies point **toward the core**; the accepted layout is:

```
lib/ndk.dart                 public barrel — the host imports this, nothing else
  presentation_layer/        Ndk facade, NdkConfig, Initialization (composition root)
  domain_layer/              entities, port contracts, usecases/<feature> — business logic
  data_layer/                adapters implementing the ports: cache, signers,
                             verifiers, wallets, Rust bridge
  shared/ + config/ + src/   internal NIP helpers, constants, version
```

- Put new code in the **lowest layer that fits**. A new feature is a
  `domain_layer/usecases/<feature>/` plus the ports it needs.
- Full rules: [`plan/architecture.md`](plan/architecture.md), especially §3 for
  the dependency rule and known drift.
- `presentation_layer` is the only place allowed to construct adapters and wire
  use cases together (see `presentation_layer/init.dart`).
- `domain_layer` is business logic: it must not import `presentation_layer`, and
  upstream imports are architecture changes — discuss before coding. Known
  drift: `usecases/bunkers/` reaches into `data_layer/repositories/signers/`.
- `shared/` is internal-only (no third-party I/O packages); `config/` holds
  constants only.
- Public API added in `ndk_core`/`ndk_blossom`/`ndk_cashu` is re-exported from
  `lib/ndk.dart` (and `lib/entities.dart` for entities) — don't duplicate types.

## Quality gates

- `dart format --set-exit-if-changed .` clean (or `melos run check-format`).
- `flutter analyze --fatal-infos --fatal-warnings` clean (or `melos run analyze`).
- `dart test test` green (or `melos run test:dart`). New or changed behaviour
  ships with meaningful tests, not coverage padding; aim ≥85% on touched code.
  Run the relevant `test/scenarios/` integration test when touching the
  request/broadcast flow.
- Tests build their `Ndk` with `createTestNdk` (`test/helpers/test_ndk.dart`), so
  that CI can run them on the engines and on the pipelines. Use
  `NDK_TEST_PIPELINE=1 dart test test` for the latter. Only a test that chooses a
  pipeline or routing policy itself calls `Ndk(...)`.
- **Rust bridge** (`rust/`, `lib/src/rust_lib.dart`,
  `lib/data_layer/repositories/{verifiers,signers}/*rust*`): rebuild the native
  libraries when touching rust code
- Public API changes update the exports in `lib/ndk.dart` and the package
  `CHANGELOG.md`.

## Comments

- **No comments in code.** If a comment is needed, the code is not good enough
  or the architecture needs to change — fix that instead.
- **No hotfix/TODO/FIXME/dated comments** — they go stale immediately. Open an
  issue and delete the comment.
- The only permitted comments are `///` dartdoc on public API (required by
  `CONTRIBUTING.md`); document the contract, never the how.

## Markdown

- Agents must **not create or edit markdown (`.md`) files unless the user
  explicitly asks for it** — no new docs, no `README`/`CHANGELOG`/doc edits on
  the side. Deliver code, tests and config by default.
