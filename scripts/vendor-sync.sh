#!/usr/bin/env bash
# TavernShift — re-vendor the gno.land/p/... dependencies from a local
# Gno source tree (~/gno-src, v1.8.0). Non-test files only; see
# vendor/VENDOR.md for why they exist. No network is used.
# If ~/gno-src is absent this is a no-op with a warning.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$HOME/gno-src/examples/gno.land/p"

if [ ! -d "$SRC/nt/avl/v0" ]; then
  echo "WARN: Gno source tree not found at $SRC — vendor/ left as-is." >&2
  exit 0
fi

for p in nt/avl/v0 nt/markdown/sanitize/v0 nt/testutils/v0 nt/uassert/v0 nt/ufmt/v0 onbloc/diff/v0; do
  d="$ROOT/vendor/gno.land/p/$p"
  mkdir -p "$d"
  cp "$SRC/$p"/*.gno "$SRC/$p/gnomod.toml" "$d"/
  rm -f "$d"/*_test.gno
  echo "vendored $p"
done

echo "Done. Run scripts/check.sh to verify the tests still pass."
