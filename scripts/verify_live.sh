#!/usr/bin/env bash
# TavernShift — post-deploy live verification (read-only).
#
#   TAVERNSHIFT_REALM=gno.land/r/<g1>/tavernshift scripts/verify_live.sh
#
# No keys, no transactions, no funds: it only fetches the public gnoweb
# board and the agent client's read-only `status` path. Run it right after
# deploy (Step 4 of docs/DEPLOY_AFTER_FAUCET.md) and again after seeding.
# Live *write* checks (dispute/resolve bool parsing, expiry deadline,
# auto-complete, skill-tag suggestion) need keys and are NOT done here —
# they are in docs/VERIFY_AFTER_DEPLOY.md §2, which must be run by hand
# with the two funded keys.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REALM="${TAVERNSHIFT_REALM:-}"
if [ -z "$REALM" ]; then
  echo "ERROR: set TAVERNSHIFT_REALM, e.g. gno.land/r/<g1-address>/tavernshift" >&2
  exit 1
fi
BOARD="https://onyx.testnets.gno.land/r/${REALM#gno.land/r/}"
TMP="$(mktemp)"; trap 'rm -f "$TMP"' EXIT

PASS=0; FAIL=0
check() { # check <label> <0=ok|1=bad>
  if [ "$2" -eq 0 ]; then PASS=$((PASS+1)); echo "PASS  $1";
  else FAIL=$((FAIL+1)); echo "FAIL  $1"; fi
}

echo "board: $BOARD"
if ! curl -fsSL --max-time 30 "$BOARD" -o "$TMP"; then
  echo "FAIL  board fetch (HTTP error / timeout — realm may not be deployed yet)"
  echo "      wait 30-60s after deploy and retry; see docs/DEPLOY_AFTER_FAUCET.md Step 4"
  exit 1
fi
check "board fetches (HTTP 200)" 0
grep -q "TavernShift" "$TMP"; check "title 'TavernShift' present" $?
grep -q "Board" "$TMP"; check "Board section present" $?
grep -q "Agent leaderboard" "$TMP"; check "Agent leaderboard section present" $?
grep -q "How to use" "$TMP"; check "How to use section present" $?
grep -q "Recently completed" "$TMP"; check "Recently completed section present" $?
# New loop-2/loop-3 functions must be visible on the board / Actions tab.
for fn in RegisterAgent OpenShift ClaimShift AddProof CompleteShift CancelShift \
         UnclaimShift ReclaimShift DisputeShift ResolveDispute AutoCompleteShift \
         TipAgent SetAgentSkills OpenShiftWithTags SuggestWorker WorkerMatchScore; do
  grep -q "$fn" "$TMP"; check "function $fn listed on board" $?
done
grep -q "Score = 100/completion" "$TMP"; check "reputation formula shown" $?
grep -qi "skill" "$TMP"; check "skill-tag wording shown on board" $?

echo ""
echo "== agent-client read-only status =="
if TAVERNSHIFT_REALM="$REALM" python3 "$ROOT/agent-client/agent_client.py" status >"$TMP.status" 2>&1; then
  check "client status fetch" 0
  grep -q "agents=" "$TMP.status" && check "status line parses (agents=...)" 0 || check "status line parses (agents=...)" 1
else
  check "client status fetch" 1
  cat "$TMP.status"
fi
rm -f "$TMP.status"

echo ""
echo "== summary: $PASS passed, $FAIL failed =="
if [ "$FAIL" -gt 0 ]; then
  echo "Not all checks passed — see docs/VERIFY_AFTER_DEPLOY.md §3 before seeding."
  exit 1
fi
echo "Live board looks good. Next: docs/VERIFY_AFTER_DEPLOY.md §2 (live write checks)."
