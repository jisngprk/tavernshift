#!/usr/bin/env bash
# TavernShift — local quality gates: fmt, lint, tests, agent-client syntax.
#
#   scripts/check.sh
#
# Runs the realm tests the way they work in a fresh clone: the repo root
# has a gnowork.toml, and the gno.land/p/... dependencies are vendored
# under vendor/ (see vendor/VENDOR.md), so `gno test` runs fully offline
# with no mainnet RPC fetch. Set GNOROOT to the installed Gno source tree
# if the release binary's build-time stdlib path does not exist.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export PATH="$HOME/.gno/bin:$PATH"

if ! command -v gno >/dev/null; then
  echo "ERROR: gno not found. Install the toolchain (v1.8.0) first — see README.md." >&2
  exit 1
fi

# Respect an explicit GNOROOT. The release binary can embed a CI path;
# use the local installation without writing privileged /__w symlinks.
if [ -z "${GNOROOT:-}" ] && [ -d "$HOME/gno-src/gnovm/stdlibs" ]; then
  export GNOROOT="$HOME/gno-src"
fi
if [ -n "${GNOROOT:-}" ] && [ ! -d "$GNOROOT/gnovm/stdlibs" ]; then
  echo "ERROR: GNOROOT must point to a Gno source tree containing gnovm/stdlibs." >&2
  exit 1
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
