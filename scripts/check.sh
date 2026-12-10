#!/usr/bin/env bash
# TavernShift — local quality gates: fmt, lint, tests, agent-client syntax.
#
#   scripts/check.sh
#
# Runs the realm tests the way they work in a fresh clone: the repo root
# has a gnowork.toml, and the gno.land/p/... dependencies are vendored
# under vendor/ (see vendor/VENDOR.md), so `gno test` runs fully offline
# with no mainnet RPC fetch. The gno v1.8.0 binary also embeds the
# build-time stdlib path /__w/gno/gno/gnovm/stdlibs, so this script makes
# sure that path resolves to the local source tree (symlink, created once)
# when the tree exists; on a normally installed toolchain it is a no-op.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export PATH="$HOME/.gno/bin:$PATH"

if ! command -v gno >/dev/null; then
  echo "ERROR: gno not found. Install the toolchain (v1.8.0) first — see README.md." >&2
  exit 1
fi

# Stdlib path workaround (see header). Needs permission to create /__w.
# Only needed on machines whose gno binary was built with /__w baked in.
if [ ! -e /__w/gno/gno/gnovm/stdlibs ] && [ -d "$HOME/gno-src" ]; then
  if mkdir -p /__w/gno 2>/dev/null; then
    ln -sfn "$HOME/gno-src" /__w/gno/gno
    echo "created /__w/gno/gno -> $HOME/gno-src"
  else
    echo "WARN: /__w/gno/gno/gnovm/stdlibs is missing and /__w is not writable." >&2
    echo "If gno test fails on stdlib paths, run as root: mkdir -p /__w/gno && ln -s $HOME/gno-src /__w/gno/gno" >&2
  fi
fi

echo "== gno fmt (must be clean) =="
FMT_OUT="$(cd "$ROOT/realm" && gno fmt -diff ./...)"
if [ -n "$FMT_OUT" ]; then
  echo "ERROR: gno fmt would reformat realm files:" >&2
  echo "$FMT_OUT" >&2
  exit 1
fi

echo "== gno lint =="
(cd "$ROOT/realm" && gno lint .)

echo "== gno test (vendored, offline) =="
(cd "$ROOT/realm" && gno test -v .)

echo "== agent client compiles =="
python3 -m py_compile "$ROOT/agent-client/agent_client.py"

echo "ALL CHECKS PASSED"
