# Vendored Gno dependencies

`gno test` in a fresh clone used to fail: the toolchain fetches
`gno.land/p/...` packages from the mainnet RPC, which fails on TLS in
restricted networks — so a judge's first command failed. These copies let
`gno test` run fully offline.

## How it works

- The repo root has an (empty) `gnowork.toml`. In workspace mode the `gno`
  loader discovers local packages by their `gnomod.toml` module path, so
  the imports in `realm/` resolve to these copies instead of the RPC.
- No `replace` directives are used (`gnomod.toml` stays clean), so
  **deployment is unaffected**: `gnokey maketx addpkg -pkgdir realm/`
  uploads only `realm/`, and the vendored packages are never submitted.
- Run `scripts/check.sh` (or plain `gno test ./...` inside `realm/`) to
  verify. No network is touched.

## Provenance

Copied verbatim from the Gno source tree at `~/gno-src`
(toolchain v1.8.0, `gno.land` master as of 2026-12-10), non-test files only
(`*_test.gno` removed — their own tests need further deps we do not use):

| Vendored package | Used by |
|---|---|
| `gno.land/p/nt/avl/v0` | realm state (agents/shifts trees) |
| `gno.land/p/nt/markdown/sanitize/v0` | `Render()` sanitization |
| `gno.land/p/nt/testutils/v0` | tests only (`TestAddress`, realms) |
| `gno.land/p/nt/uassert/v0` | tests only (assertions) |
| `gno.land/p/nt/ufmt/v0` | via `uassert` |
| `gno.land/p/onbloc/diff/v0` | via `uassert` |

Upstream license: Apache-2.0 (see the Gno repository `LICENSE.md`).
These files are **not** TavernShift code — do not edit them by hand.

## Refreshing

```sh
scripts/vendor-sync.sh   # re-copies from ~/gno-src (v1.8.0); no-op if absent
```

After a refresh, run `scripts/check.sh` — it must still print
`ALL CHECKS PASSED` with the same test count.
