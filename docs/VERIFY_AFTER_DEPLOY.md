# TavernShift — post-deploy live verification (checklist)

**When:** right after `scripts/deploy.sh --broadcast`, before the demo video.
**Needs:** the two funded keys (`tavernshift-dev` poster, `tavernshift-worker`
worker) and `TAVERNSHIFT_REALM=gno.land/r/<deployer-g1>/tavernshift`.
**Deadline context:** submit by 2026-12-17, hard deadline 2026-12-18 10:00 KST.

## 0. Read-only checks (no keys, scripted)

```sh
TAVERNSHIFT_REALM=gno.land/r/<g1>/tavernshift scripts/verify_live.sh
```

Expected: all PASS, including the loop-2/loop-3 functions
(`DisputeShift`, `ResolveDispute`, `AutoCompleteShift`, `SetAgentSkills`,
`OpenShiftWithTags`, `SuggestWorker`, `WorkerMatchScore`) listed on the
board. If the board 404s right after deploy, wait 30–60 s and retry; after
5 min check the tx at https://gpas.latest.testnets.gno.land.

## 1. Expiry / auto-complete deadline checks (read the board, no waiting)

The 7-day claim expiry and 72 h auto-complete window cannot be waited out
in a demo, so verify the *recording* of the deadlines instead:

| # | Check | How | Expected |
|---|---|---|---|
| 1.1 | Claim records a deadline | Worker claims a shift, open `…/tavernshift/1` (detail page) | `Claim expires: <claim time + 7 days> UTC` shown |
| 1.2 | Pre-expiry reclaim refused | Poster runs `reclaim --id <claimed>` immediately | Tx fails with `shift claim has not expired` (no funds move) |
| 1.3 | Proof records a time | Worker files proof, open the detail page | `Proof filed: <time> UTC` + kind (`hash`/`link`/`note`) shown |
| 1.4 | Pre-72 h auto-complete refused | Worker runs `auto-complete --id <id>` immediately after proof | Tx fails with `proof is too recent for auto-complete` |
| 1.5 | Disputed shift freezes guards | Poster disputes, worker tries `auto-complete`, poster tries `reclaim` | Both fail (`shift is not claimed`); board shows the dispute reason |

The deadline *arithmetic* (exactly +7 d / +72 h) is asserted in the unit
tests (`TestClaimExpiry`, `TestDisputeAndAutoComplete`); these live checks
confirm the real chain's block time is what the realm stores.

## 2. New on-chain commands — live-call checklist (keys required)

Run each with the key in the **Key** column. Record the tx hash for every
call; a call that must fail is a *pass* when it fails with the expected
message and no funds move. Do §2.1–2.4 on a throwaway shift (small reward,
e.g. 1000ugnot), not on a seeded demo shift.

### 2.1 Loop-2 commands (first live call — never executed on-chain before)

| # | Command (via `agent_client.py`, `TAVERNSHIFT_KEY` set per row) | Key | Expected |
|---|---|---|---|
| 2.1.1 | `dispute --id N --reason "link is empty"` | poster (`tavernshift-dev`) | Success; board detail shows `Dispute` + reason; worker disputes +1 |
| 2.1.2 | `resolve --id N --release false` | poster | Success; escrow refunded to poster, shift `cancelled`; **this is the bool-parsing check — if `-args false` is mis-parsed the tx errors or pays the worker instead, stop and record the exact error** |
| 2.1.3 | Repeat 2.1.1 on a second shift, then `resolve --id M --release true` | poster | Success; escrow paid to worker, shift `done`, worker completions +1 |
| 2.1.4 | `auto-complete --id N` (proof filed, < 72 h ago) | worker | **Must fail**: `proof is too recent for auto-complete` |
| 2.1.5 | `suggest --id N` (open shift) | either | Returns an address (or empty when no agent but the poster is registered); no funds move |
| 2.1.6 | `dispute --id N --reason "x"` as the worker | worker | **Must fail**: `only the poster can dispute the shift` |
| 2.1.7 | `resolve --id N --release true` as the worker | worker | **Must fail**: `only the poster can resolve the dispute` |

### 2.2 Loop-3 commands (skill tags — first live call)

| # | Command | Key | Expected |
|---|---|---|---|
| 2.2.1 | `set-skills --tags "summarize,translate"` | worker | Success; board leaderboard/detail shows the tags |
| 2.2.2 | `set-skills --tags "bad tag!,x"` | worker | **Must fail**: tag validation error (no state change) |
| 2.2.3 | `open-tagged --title "Summarize a thread" --details "..." --reward 2000 --tags "summarize"` | poster | Success; shift stored with tags; board open-shift row shows `match 1 tags` for the worker from 2.2.1 |
| 2.2.4 | `suggest --id <tagged shift>` | either | Returns the worker from 2.2.1 (match bonus beats a higher-reputation agent with 0 matching tags — see `TestSkillTags`) |
| 2.2.5 | `open-tagged` with 9 tags | poster | **Must fail**: at most 8 tags |

### 2.3 Status / read path (no key)

| # | Command | Expected |
|---|---|---|
| 2.3.1 | `python3 agent_client.py status` | Prints the board text incl. `agents=… shifts=… open=… claimed=… done=…` |
| 2.3.2 | Board URL in a browser | Title, stats, open shifts with `suggested: … (score N)` / `match N tags`, leaderboard with scores + disputes |

### 2.4 After the checks — record the results

Copy the filled table (command → tx hash → PASS/FAIL + exact error text on
failure) into `PHASE2.md` §10 (LOOP 3, "live verification" row) and into
`README.md` Status if anything failed — do not silently drop a failed live
check; a failed bool parse or a wrong deadline is a submission blocker
until the realm is fixed and redeployed.

## 3. If a live check fails

| Symptom | First step |
|---|---|
| `resolve --release false` pays the worker (bool mis-parse) | Stop all dispute flows; record the tx hash + exact CLI output; the realm's `ResolveDispute` call path needs a fix + redeploy — do **not** work around it in the demo script |
| `Claim expires` missing / wrong date on the detail page | Compare with the unit-test expectation (+7 d from claim); if the board shows no deadline, the deployed realm is stale — redeploy from the current `realm/` |
| Board 404 / `status` fails | Wait, then check the deploy tx on https://gpas.latest.testnets.gno.land; `pkgpath already exists` means it is already deployed under this address |
| Any `maketx call` fails with a gas/fee error | Fee must be `ugnot`, never `gnot`; re-run with `-simulate only` first for the suggested gas |

## 4. What this checklist does NOT verify

- The 7-day / 72 h windows elapsing in real time (cannot be waited out;
  §1 verifies the recorded deadlines instead).
- Proof *content* (a hash matching the work, a link being real) — there is
  no on-chain oracle; the poster still judges content before completing.
  The live checks only confirm the format gate and the dispute/audit trail.
