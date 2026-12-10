#!/usr/bin/env bash
# TavernShift — deploy the realm to the Onyx testnet.
#
#   scripts/deploy.sh --simulate     dry run: checks + gas simulation only (default)
#   scripts/deploy.sh --broadcast    real deploy (needs a funded key)
#
# Required env:
#   TAVERNSHIFT_ADDRESS   deployer g1 address, e.g. g1abc... (also the realm namespace)
# Optional env:
#   TAVERNSHIFT_KEY       gnokey key name (default: tavernshift-dev)
#   TAVERNSHIFT_SKIP_TESTS=1   skip the local gno test run
#
# This script never creates keys and never touches the faucet. It only spends
# what the deployer key already holds on Onyx. See docs/DEPLOY_AFTER_FAUCET.md
# for the full step-by-step procedure (faucet first, then this script).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
KEY="${TAVERNSHIFT_KEY:-tavernshift-dev}"
ADDRESS="${TAVERNSHIFT_ADDRESS:-}"
REMOTE="https://rpc.onyx.testnets.gno.land:443"
CHAIN="onyx-1"
MIN_BALANCE_UGNOT=25000000 # max-deposit 20M + gas fee 1M + margin
MODE="simulate"

usage() {
  echo "Usage: TAVERNSHIFT_ADDRESS=g1... scripts/deploy.sh [--simulate|--broadcast]"
  echo "  --simulate   dry run (default): checks + '-simulate only', no broadcast"
  echo "  --broadcast  real deploy to Onyx testnet"
  exit "${1:-0}"
}

for arg in "$@"; do
  case "$arg" in
    --simulate) MODE="simulate" ;;
    --broadcast) MODE="broadcast" ;;
    -h|--help) usage 0 ;;
    *) echo "ERROR: unknown argument: $arg" >&2; usage 1 ;;
  esac
done

export PATH="$HOME/.gno/bin:$PATH"
command -v gnokey >/dev/null || { echo "ERROR: gnokey not found on PATH (expected ~/.gno/bin)." >&2; exit 1; }

if [ -z "$ADDRESS" ]; then
  echo "ERROR: set TAVERNSHIFT_ADDRESS to your g1 address (from 'gnokey list')." >&2
  exit 1
fi
case "$ADDRESS" in
  g1*) ;;
  *) echo "ERROR: TAVERNSHIFT_ADDRESS must start with g1 (got: $ADDRESS)." >&2; exit 1 ;;
esac

echo "== 1. key check =="
if ! gnokey list 2>/dev/null | grep -q "$KEY"; then
  echo "ERROR: key '$KEY' not found. Create it first — see docs/GNOKEY.md." >&2
  echo "  gnokey add $KEY   (Park only; keep the mnemonic safe)" >&2
  exit 1
fi
echo "key '$KEY' found"

echo "== 2. balance check ($ADDRESS) =="
BALANCE_OUT="$(gnokey query bank/balances/"$ADDRESS" -remote "$REMOTE" 2>&1)" \
  || { echo "ERROR: balance query failed:" >&2; echo "$BALANCE_OUT" >&2; exit 1; }
echo "$BALANCE_OUT"
BALANCE="$(echo "$BALANCE_OUT" | grep -oE '[0-9]+ugnot' | head -1 | grep -oE '[0-9]+' || true)"
if [ -z "$BALANCE" ]; then
  echo "WARN: could not parse ugnot balance from the output above — continuing, but"
  echo "      make sure the faucet funded this address before broadcasting."
elif [ "$BALANCE" -lt "$MIN_BALANCE_UGNOT" ]; then
  echo "Balance is ${BALANCE}ugnot, below the ${MIN_BALANCE_UGNOT}ugnot safety margin."
  if [ "$MODE" = "broadcast" ]; then
    echo "ERROR: refusing to broadcast — fund the address from https://faucet.gno.land first." >&2
    exit 1
  fi
  echo "WARN: simulation may still run, but broadcast will fail until funded."
else
  echo "balance ${BALANCE}ugnot — OK (>= ${MIN_BALANCE_UGNOT}ugnot)"
fi

echo "== 3. realm namespace =="
PKGPATH="gno.land/r/$ADDRESS/tavernshift"
if grep -q "$PKGPATH" "$ROOT/realm/gnomod.toml"; then
  echo "gnomod.toml already points at $PKGPATH"
elif grep -q "gno.land/r/dev/tavernshift" "$ROOT/realm/gnomod.toml"; then
  sed -i "s|gno.land/r/dev/tavernshift|$PKGPATH|" "$ROOT/realm/gnomod.toml"
  echo "updated gnomod.toml module to $PKGPATH"
  echo "NOTE: this changes the repo file — commit it so the deployed path matches the repo."
else
  echo "ERROR: gnomod.toml points at an unexpected module (not dev, not $ADDRESS)." >&2
  grep "^module" "$ROOT/realm/gnomod.toml" >&2
  exit 1
fi

if [ "${TAVERNSHIFT_SKIP_TESTS:-0}" != "1" ]; then
  echo "== 4. local checks =="
  "$ROOT/scripts/check.sh"
else
  echo "== 4. local checks skipped (TAVERNSHIFT_SKIP_TESTS=1) =="
fi

echo "== 5. addpkg ($MODE) =="
# -simulate only = dry run (no broadcast). -simulate test = simulate, then broadcast.
if [ "$MODE" = "simulate" ]; then
  SIMULATE="only"
else
  SIMULATE="test"
fi
gnokey maketx addpkg \
  -pkgpath "$PKGPATH" \
  -pkgdir "$ROOT/realm" \
  -broadcast \
  -simulate "$SIMULATE" \
  -gas-wanted 100000000 \
  -gas-fee 1000000ugnot \
  -max-deposit 20000000ugnot \
  -chainid "$CHAIN" \
  -remote "$REMOTE" \
  "$KEY"

if [ "$MODE" = "broadcast" ]; then
  echo ""
  echo "Deployed. Waiting a few seconds, then verify:"
  sleep 5
  echo "  Board:    https://onyx.testnets.gno.land/r/$ADDRESS/tavernshift"
  echo "  Explorer: https://onyx.testnets.gno.land (search $ADDRESS)"
  echo "Next: seed demo data with scripts/seed_demo.sh — see docs/DEPLOY_AFTER_FAUCET.md §5."
else
  echo ""
  echo "Simulation OK — nothing was broadcast."
  echo "To deploy for real: TAVERNSHIFT_ADDRESS=$ADDRESS scripts/deploy.sh --broadcast"
fi
