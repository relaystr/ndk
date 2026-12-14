# NDK — agent guide

Melos monorepo of Dart/Flutter packages implementing the Nostr protocol. Most
packages are **libraries** consumed by host apps; only `packages/sample-app` is
an app.

## Packages (`packages/`)

- **`ndk`** — the developer facade; depends on `ndk_core`/`ndk_blossom`/`ndk_cashu`
  and re-exports them. Import `package:ndk/ndk.dart`.
- **`ndk_core`** — pure-Dart engine: relay connections, NIP-42 auth, requests.
  `ndk` is built on it.
- **`ndk_blossom`** — Blossom (BUD-*) file storage, depends only on `ndk_core`.
- **`ndk_cashu`** — Cashu (NUT) wallet support.
- **`ndk_flutter`** — Flutter widgets and Flutter-only signers.
- **`objectbox`**, **`sembast`**, **`drift`**, **`sqlite3`** — cache-manager
  backends.
- **`bc_ur`** — UR (Uniform Resources) encoding/decoding.
- **`ndk_cache_manager_test_suite`** — shared conformance tests for caches.
- **`cli`** — the `ndk` command-line tool. **`sample-app`** — the example app.

`doc/` (retype docs), `skills/` (agent skills), `tools/` and root `install.sh`
support the packages; CI lives in `.github/workflows/`.

## Per-package guides

Each library package is expected to carry its own `AGENTS.md` covering the same
ground: **never crash**, architecture and the dependency rule, quality gates,
comments and markdown. Use [`packages/ndk_core/AGENTS.md`](packages/ndk_core/AGENTS.md)
as the template. Guides exist today for `ndk_core`, `ndk` and `ndk_blossom`; add
one when you work in another package, don't duplicate them at the root.

Guides point at a `plan/architecture.md` in the same package — the
clean-architecture source of truth for layers, ports/adapters and the dependency
rule (`ndk_core`, `ndk` and `ndk_blossom` each have one).

## Workspace commands

```bash
melos bootstrap          # resolve all workspace packages
melos run analyze        # flutter analyze --fatal-infos --fatal-warnings
melos run check-format   # dart format --set-exit-if-changed .
melos run test           # dart + flutter tests
melos run build          # native libs (Rust bridge, XCFramework, .tar.gz)
```

Bump versions with `melos version`; its pre-commit hook updates
`packages/ndk/lib/src/version.dart`.
