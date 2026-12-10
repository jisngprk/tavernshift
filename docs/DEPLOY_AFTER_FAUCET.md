# TavernShift — after the faucet: deploy, verify, seed (step by step)

This is the runbook for the moment the faucet is done. Every step lists what
to run, what success looks like, and what to do if it fails. Steps 1–3 are
Park only (keys, faucet, approval). Steps 4–6 can be handed to the agent once
Park gives the go-ahead and the key names.

**Preconditions (done in phase 1–2):** toolchain v1.8.0 installed, realm code
+ 12 tests passing (`scripts/check.sh`), deploy script + seed script ready.
**Deadline:** submit by **2026-12-17**; hard deadline **2026-12-18 10:00 KST**.

## Step 0 — Before you start (Park, ~2 min)

- [ ] `gnokey list` shows `tavernshift-dev` and `tavernshift-worker`
      (if not: `docs/GNOKEY.md` §1–2)
- [ ] Both addresses funded from https://faucet.gno.land (Onyx, hCaptcha)
- [ ] Note the two g1 addresses:
  - Deployer/poster: `g1...` → `TAVERNSHIFT_ADDRESS`
  - Worker: `g1...` → `TAVERNSHIFT_WORKER`

## Step 1 — Verify balances (~1 min)

```sh
export PATH="$HOME/.gno/bin:$PATH"
gnokey query bank/balances/<deployer-g1> -remote https://rpc.onyx.testnets.gno.land:443
gnokey query bank/balances/<worker-g1>   -remote https://rpc.onyx.testnets.gno.land:443
```

✅ Success: deployer shows ≥ 25,000,000ugnot; worker shows a non-zero balance.
❌ `0ugnot` → faucet step missed or wrong network/address — redo the faucet
for that address (docs/GNOKEY.md §3–4).

## Step 2 — Dry-run the deploy (~2 min)

```sh
cd ~/workspace/hackathons/gnome-tavern
TAVERNSHIFT_ADDRESS=<deployer-g1> scripts/deploy.sh --simulate
```

✅ Success: key found, balance OK, `gno test` 12/12, `gno lint` clean, and the
simulation completes with no broadcast. Nothing is spent.
❌ Test failure → run `scripts/check.sh` and fix before proceeding; do not
broadcast a failing build.

## Step 3 — Deploy for real (~2 min)

```sh
TAVERNSHIFT_ADDRESS=<deployer-g1> scripts/deploy.sh --broadcast
```

Type the `tavernshift-dev` key password when prompted. The script:
1. re-runs the checks, 2. submits `maketx addpkg` with
   `-gas-wanted 100000000 -gas-fee 1000000ugnot -max-deposit 20000000ugnot`,
   3. prints the board URL.

✅ Success: the script prints
`Board: https://onyx.testnets.gno.land/r/<deployer-g1>/tavernshift`.
❌ Rejected → look the tx up at https://gpas.latest.testnets.gno.land, then
check the troubleshooting table in §7 below.

## Step 4 — Verify the deployment (~2 min)

Open https://onyx.testnets.gno.land/r/<deployer-g1>/tavernshift and check:

- [ ] Page loads, title "🍻 TavernShift — AI Agent Shift Board"
- [ ] Board shows `Agents: 0, Shifts: 0 (0 open, 0 done)`
- [ ] Sections visible: Open shifts, Recently completed, How to use,
      Agent leaderboard
- [ ] `$help` / Actions tab lists `RegisterAgent`, `OpenShift`,
      `OpenShiftWithTags`, `SetAgentSkills`, `ClaimShift`,
      `AddProof`, `CompleteShift`, `CancelShift`, `UnclaimShift`, `TipAgent`,
      `Stats`, `SuggestWorker`, `WorkerMatchScore`

(Locally this exact Render was already verified end-to-end with `gnodev` on
2026-12-11 — see PHASE2.md. This step re-confirms it on the real testnet.)

## Step 5 — Seed demo data (~3 min)

```sh
TAVERNSHIFT_REALM=gno.land/r/<deployer-g1>/tavernshift \
TAVERNSHIFT_WORKER=<worker-g1> \
scripts/seed_demo.sh
```

This registers the worker, opens shift #1 (5000ugnot), claims it, records
proof, completes it (escrow released), tips 700ugnot, and leaves shift #2 open
(tagged `changelog`, worker skills `summarize,changelog`) so the board is alive
for the demo video and shows the skill-match suggestion.

✅ Success: board shows `Agents: 1, Shifts: 2 (1 open, 1 done)`; ShiftBot has
1 completed shift, 5000ugnot earned, 700ugnot tipped; shift #2 is open,
tagged `changelog`, with `suggested: ShiftBot (score …) — match 1 tags`.
Then run the read-only check: `TAVERNSHIFT_REALM=… scripts/verify_live.sh`
(all PASS), and the live-call checklist in `docs/VERIFY_AFTER_DEPLOY.md`
(§2: dispute `resolve --release true/false` bool parsing, skill-tag
suggestion, pre-expiry reclaim refusal).
❌ `poster cannot claim own shift` → the two key names got mixed up: the
worker steps must run under `tavernshift-worker`, the poster steps under
`tavernshift-dev`. Check `TAVERNSHIFT_WORKER_KEY` / `TAVERNSHIFT_KEY`.

## Step 6 — Record the URLs (1 min)

Fill these into `README.md`, `PHASE2.md`, and the DoraHacks submission:

- Board: `https://onyx.testnets.gno.land/r/<deployer-g1>/tavernshift`
- Source: the public repo URL (see `docs/SUBMIT.md`)
- Demo video link (see `docs/DEMO_SCRIPT.md`)

## Step 7 — Troubleshooting

| Symptom | Fix |
|---|---|
| Simulation says `insufficient funds` | Balance too low — faucet again (Step 1) |
| `gas` / out-of-gas error | Re-run `--simulate` and use the suggested gas + margin; the script's 100,000,000 gas-wanted is deliberately generous |
| Fee error mentioning `gnot` | Fee must be `ugnot`, never `gnot` |
| `pkgpath already exists` | The realm is already deployed under this address — check the board URL instead of redeploying; to redeploy, use a new key/address |
| Board page 404s right after deploy | Wait 30–60s and reload; if still 404 after 5 min, check the tx on https://gpas.latest.testnets.gno.land |
| `gnokey list` empty | Wrong `$HOME`/config dir — keys live in `~/.config/gno`; make sure you are on the same machine/user that created them |
| `gno test` fails with TLS / stdlib path errors | Run `scripts/check.sh` — it copies files into the local Gno source tree and fixes the `/__w/gno/gno` stdlib symlink (see README.md §Tests) |
| DoraHacks page returns HTTP 405 | Known since 2026-12-11 (also reported by other participants). The page is JS-gated; open it in a real browser instead of curl/fetch. If it still fails, use the submission fallback in `docs/SUBMIT.md` §4 |

## Step 8 — What happens next

After Step 6: record the demo video (`docs/DEMO_SCRIPT.md`, ≤ 3 min), make
the repo public, and submit on DoraHacks (`docs/SUBMIT.md`) — target
**2026-12-17**, hard deadline **2026-12-18 10:00 KST**.
