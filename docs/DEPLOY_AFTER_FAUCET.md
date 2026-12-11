# TavernShift — after-faucet runbook

Status: deployment ready — awaiting faucet. No Onyx deployment or real-call
verification is claimed. Park performs all key, faucet, deployment and seed
transactions below. Read-only checks can be handed off with the realm path.
Target submission: 2026-12-17; recorded hard deadline: 2026-12-18 10:00 KST.

## 0. Set up one shell (Park, about 5 minutes)

Start at the repository root. Prerequisites: Bash, Python 3, curl, Gno v1.8.0
binaries in `~/.gno/bin`, matching Gno source at `~/gno-src` (or set GNOROOT
to its actual location), and both funded keys from [GNOKEY.md](GNOKEY.md).
Do not create replacement keys just because the wrong home directory is active.

```sh
cd ~/workspace/hackathons/gnome-tavern
export PATH="$HOME/.gno/bin:$PATH"
export GNOROOT="$HOME/gno-src"
export TAVERNSHIFT_KEY=tavernshift-dev
export TAVERNSHIFT_WORKER_KEY=tavernshift-worker
export RPC=https://rpc.onyx.testnets.gno.land:443
export CHAIN=onyx-1
gnokey list
read -r -p 'Poster g1 address from the key list: ' TAVERNSHIFT_ADDRESS
read -r -p 'Worker g1 address from the key list: ' TAVERNSHIFT_WORKER
export TAVERNSHIFT_ADDRESS TAVERNSHIFT_WORKER
export TAVERNSHIFT_REALM="gno.land/r/$TAVERNSHIFT_ADDRESS/tavernshift"
export BOARD="https://onyx.testnets.gno.land/r/$TAVERNSHIFT_ADDRESS/tavernshift"
printf 'Realm: %s\nBoard: %s\n' "$TAVERNSHIFT_REALM" "$BOARD"
scripts/check.sh
```

The addresses are intentionally entered from Park's key list: no funded
addresses have been supplied, so this runbook does not invent them. Match
each address to its key name and require two distinct addresses. Stop on a
missing binary, missing key, or failing check. For stdlib errors, check that
`$GNOROOT/gnovm/stdlibs` exists; keep `gnowork.toml` and `vendor/` in the repo.
No source-tree copy or privileged `/__w` symlink is needed. Expected: 12 tests,
clean fmt/lint, Python syntax pass, `ALL CHECKS PASSED`.

## 1. Confirm balances (Park, about 1 minute)

```sh
gnokey query "bank/balances/$TAVERNSHIFT_ADDRESS" -remote "$RPC"
gnokey query "bank/balances/$TAVERNSHIFT_WORKER" -remote "$RPC"
```

Require poster ≥25,000,000ugnot for the deploy script's safety threshold and
worker ≥8,000ugnot for four seed calls. After deployment, re-query: the
poster needs ≥16,700ugnot for four seed fees plus 8,700ugnot rewards/tip.
Each client call uses gas-wanted 2,000,000 and gas-fee 2,000ugnot; budget
additional fees/rewards for verification and recording. Zero, unparseable,
or insufficient balances mean stop and have Park fund the correct Onyx
address. An RPC error is not proof of an empty balance; retry the query.

## 2. Simulate deployment (Park, about 2 minutes)

```sh
scripts/deploy.sh --simulate
```

This runs checks and addpkg simulation only: gas-wanted 100,000,000,
gas-fee 1,000,000ugnot, max-deposit 20,000,000ugnot, chain `onyx-1`.
It also **edits `realm/gnomod.toml`** from the dev namespace to the poster's
realm path even in simulation. Inspect that diff; ensure it matches the
key/address above. Do not set `TAVERNSHIFT_SKIP_TESTS=1`. Success requires
`Simulation OK` and no failed transaction result. A balance-parser warning
is not approval to continue: resolve it with Step 1 first.

For gas failure, stop, review the reported estimate, change the script's
explicit gas limit if necessary, and re-simulate before broadcasting.
For an unexpected module path, inspect the file and intended namespace;
do not overwrite an existing deployment path blindly.

## 3. Broadcast deployment (Park, about 2 minutes)

```sh
scripts/deploy.sh --broadcast
```

Enter the poster key password privately. Save the transaction hash and
successful execution result, then verify Step 4; a printed URL alone does
not prove deployment. If rejected or timed out, inspect the transaction
receipt via the configured Onyx RPC before retrying. For `pkgpath already
exists`, inspect the existing source and board; do not redeploy blindly.
A new namespace/key requires a new Park decision and a repeat of Steps 0–2.

## 4. Check the empty board (read-only, about 2 minutes)

```sh
curl --fail --show-error --silent -o /tmp/tavernshift-board.html \
  -w 'HTTP %{http_code}\n' "$BOARD"
scripts/verify_live.sh
```

Require HTTP 200, TavernShift title, Board, Open shifts, Recently completed,
How to use, and Agent leaderboard. For a new realm expect `Agents: 0` and
`Shifts: 0 (0 open, 0 claimed, 0 done)`. Open `$BOARD` in a browser and
click **Actions** (`$help` suffix); the script checks the 16 board-facing
functions across Actions/Source and all 20 export names in deployed Source.
The installed local Actions UI renders 19 cards, omitting `SuggestWorker`;
its absence from Actions alone is not a missing realm function.
Actions supplies commands; viewing it does not execute a transaction.

On 404, wait 30–60 seconds and retry. After five minutes, inspect the deploy
receipt and exact namespace. On missing functions, compare deployed Source
with `realm/tavernshift.gno`; do not seed a stale realm. Unexpected existing
agents/shifts mean the fixed-ID seed is unsafe: stop and inspect history.

## 5. Seed once, before throwaway verification calls (Park, about 3 minutes)

```sh
scripts/seed_demo.sh
scripts/verify_live.sh
python3 agent-client/agent_client.py status
```

The script broadcasts eight calls with the keys from Step 0. On an empty
realm, #1 is a 5,000ugnot summary job completed with `note:demo summary posted`;
#2 is a 3,000ugnot open changelog job. The worker has skills
`summarize,changelog`. Expected board: `Agents: 1`, `Shifts: 2 (1 open,
0 claimed, 1 done)`; ShiftBot has 1 done, 5,000ugnot earned, 700ugnot tipped,
0 disputes, reputation 220. Shift #2 shows `tags: changelog`,
`suggested: ShiftBot (score 220) — match 1 tags` (matching score 245).
Render reads these same stored agents/shifts; no frontend sync is needed.

The script is **not idempotent** and assumes IDs 1 and 2. On any failure,
stop: inspect receipts and board state, then resume only the remaining
individual commands from the script using the correct IDs/keys. Do not
rerun the whole script: duplicate registration fails and new jobs change
IDs. If the script prints transaction JSON but no receipt, inspect the CLI mode
and version before retrying. The client explicitly uses `-broadcast -simulate test`;
the inspected source already defaults to these values. A poster claiming its own
shift means the keys were mixed up. A failed fee/gas check must be resolved
by simulation before another broadcast.

## 6. Real-call gate, including the bool blocker (Park)

Follow [VERIFY_AFTER_DEPLOY.md](VERIFY_AFTER_DEPLOY.md) §2, after recording
the pristine seed checks. Use separate 1,000ugnot test shifts and record
actual IDs. Loop 3 left `resolve --release true/false` bool parsing as an
**unverified deployment blocker**, not a measured successful call.

Exact CLI bypass for that check: call `ResolveDispute` directly with lowercase
bool text, one `-args` per parameter, no `cur` argument and no embedded quotes.
The poster must already have disputed this claimed, proof-bearing test shift:

```sh
read -r -p 'Disputed test shift ID: ' SHIFT_ID
RELEASE=false  # refund; use true on a DIFFERENT disputed test shift to pay
# Simulate first; no broadcast with -simulate only.
gnokey maketx call -pkgpath "$TAVERNSHIFT_REALM" -func ResolveDispute \
  -args "$SHIFT_ID" -args "$RELEASE" -gas-wanted 2000000 -gas-fee 2000ugnot \
  -chainid "$CHAIN" -remote "$RPC" -broadcast -simulate only "$TAVERNSHIFT_KEY"
# Only after successful simulation and checking the intended branch:
gnokey maketx call -pkgpath "$TAVERNSHIFT_REALM" -func ResolveDispute \
  -args "$SHIFT_ID" -args "$RELEASE" -gas-wanted 2000000 -gas-fee 2000ugnot \
  -chainid "$CHAIN" -remote "$RPC" -broadcast -simulate test "$TAVERNSHIFT_KEY"
```

This bypasses client argument construction, not the VM parser. The local
source's `convertArgToGno` accepts literal `true`/`false`; Onyx acceptance
is still unverified. If the VM itself rejects bools, there is no demonstrated
safe operational bypass: stop, record the error, and fix/test the call path
before any redeploy. Do **not** use `maketx run` as a workaround: TavernShift's
`IsUserCall` guard rejects script callers. If false pays the worker, stop
all dispute flows and retain receipts/balances; never describe that as a pass.

## 7. Record and hand off (about 5 minutes, then video)

Append results and exact board/transaction URLs to PHASE2.md; update README
status only after the checks pass. Record seed results before test calls
change totals. Missing receipts or a failed bool check remain visible blockers.
Then use [DEMO_SCRIPT.md](DEMO_SCRIPT.md) for a roughly 2:30 recording.
If gnoweb is unavailable, capture terminal receipts and label the missing
board check; if still undeployed, use the local/simulator recording with
that label, not an Onyx claim.

Park owns public-repo creation, authenticated push, video upload and submission
via [SUBMIT.md](SUBMIT.md). Record actual public source/video URLs only after
they exist and open without authentication. If upload/submission fails, keep
the local recording and follow that document's fallback; do not claim submitted.
None of these publication steps is authorized by this documentation update.
