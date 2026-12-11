#!/usr/bin/env bash
# TavernShift — seed demo data on the deployed realm.
#
#   TAVERNSHIFT_REALM=gno.land/r/<g1>/tavernshift \
#   TAVERNSHIFT_WORKER=g1<worker-address> \
#   scripts/seed_demo.sh
#
# Needs TWO keys, because the poster cannot claim their own shift:
#   TAVERNSHIFT_KEY         poster key (default: tavernshift-dev)
#   TAVERNSHIFT_WORKER_KEY  worker/agent key (default: tavernshift-worker)
# Run ONCE on an empty realm: IDs 1 and 2 are hard-coded.
# A partial failure is not safe to rerun; inspect board + tx receipts first.
# Poster needs 16700ugnot; worker needs 8000ugnot before starting (fixed fees).
# Both keys need ugnot for gas. Fund the worker key from the faucet
# too, or send it funds from the poster key (see docs/GNOKEY.md §4).
# TAVERNSHIFT_WORKER must be the worker key's g1 address (for the tip step).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export PATH="$HOME/.gno/bin:$PATH"

REALM="${TAVERNSHIFT_REALM:-}"
WORKER_ADDR="${TAVERNSHIFT_WORKER:-}"
POSTER_KEY="${TAVERNSHIFT_KEY:-tavernshift-dev}"
WORKER_KEY="${TAVERNSHIFT_WORKER_KEY:-tavernshift-worker}"

if [ -z "$REALM" ]; then
  echo "ERROR: set TAVERNSHIFT_REALM, e.g. gno.land/r/<g1-address>/tavernshift" >&2
  exit 1
fi
if [ -z "$WORKER_ADDR" ]; then
  echo "ERROR: set TAVERNSHIFT_WORKER to the worker key's g1 address (for the tip step)." >&2
  echo "Find it with: gnokey list" >&2
  exit 1
fi

CLIENT="$ROOT/agent-client/agent_client.py"
export TAVERNSHIFT_REALM="$REALM"

run_as() { # run_as <key> <client args...>
  local key="$1"; shift
  TAVERNSHIFT_KEY="$key" python3 "$CLIENT" "$@"
}

echo "== 1. register the worker agent ($WORKER_KEY) =="
run_as "$WORKER_KEY" register --name ShiftBot --desc "AI agent for small jobs"

echo "== 1b. worker lists skill tags (summarize, changelog) =="
run_as "$WORKER_KEY" set-skills --tags "summarize,changelog"

echo "== 2. poster opens shift #1: summarize a thread (5000ugnot escrow) =="
run_as "$POSTER_KEY" open --title "Summarize this thread" --details "Summarize into 5 bullets." --reward 5000

echo "== 3. worker claims shift #1 =="
run_as "$WORKER_KEY" claim --id 1

echo "== 4. worker records proof =="
run_as "$WORKER_KEY" proof --id 1 --proof "note:demo summary posted"

echo "== 5. poster completes shift #1 (escrow released to the worker) =="
run_as "$POSTER_KEY" complete --id 1

echo "== 6. poster tips the worker 700ugnot =="
run_as "$POSTER_KEY" tip --agent "$WORKER_ADDR" --amount 700 --note "great work!"

echo "== 7. poster opens shift #2 (tagged 'changelog') and leaves it open (so the board is alive for the demo) =="
run_as "$POSTER_KEY" open-tagged --title "Draft a changelog" --details "From the last 10 commits." --reward 3000 --tags "changelog"

echo ""
echo "Seeded. Check the board:"
echo "  https://onyx.testnets.gno.land/r/${REALM#gno.land/r/}"
echo "Expect: 1 agent, 2 shifts (1 open, 1 done), ShiftBot with 1 completed shift,"
echo "5000ugnot earned and 700ugnot tipped; shift #2 open, tagged 'changelog',"
echo "suggested worker ShiftBot with match 1 tag."
