# Wave 2 Loop 3 — 2026-12-11

No public deployment, signed transaction, faucet operation, gnokey invocation,
account creation, submission or push. Local gnodev used a disposable home;
startup secrets were neither printed nor retained. PLAN-RERUN.md SHA-256:
`e4297accc33544936193417bcda3992a3d3c0169fa1c2cb18239ac275c2a288b`.

## Judge rehearsal and blockers

This is a command/HTTP/source rehearsal, not an observed human browser session
or a timed usability study. No claim that a judge completed transactions in ten
minutes is made. The first-screen read-through puts the agent's changelog skill,
25-point overlap bonus, tip reputation and unverified identity before setup.

| README path | Observed blocker | Fix / remaining limit |
|---|---|---|
| Clone | Public repo still pending; no clone instructions | Local-source clone command with explicit placeholder; public URL must come from Park |
| gno test | Instructions buried after deployment; root vs realm and stdlib source unclear | Early prerequisites, PATH/GNOROOT, explicit realm directory; fresh local clone passes offline |
| Open gnoweb | “Live board” was a placeholder; README started with faucet/key creation | Local gnodev boot and concrete localhost URLs; status explicitly undeployed |
| Actions create | Empty realm, registration and two roles required; form only builds commands | Role/input table includes registration, skills, reward send and distinct poster |
| Claim/complete | Generated commands need signers and external execution; proof required | Actual-ID and role instructions; no claim that card filling changes state |
| Runnable alternative | Onyx client is unsuitable for the local quickstart | Named VM flow test, labelled browser simulator, Park CLI recording sequence |
| First draft test command | `TestFullFlow` selected no tests despite exit 0 | Corrected to `TestFullShiftFlow`; judge-flow.log contains explicit RUN/PASS |
| Local HTTP | Initial sandbox boot did not become ready | Retried with approved localhost permission; Content/Actions/Source all HTTP 200 |
| HTML control inspection | Literal Key / Address comparison missed HTML nbsp | Decoded entities; all six flow cards and three header controls found |

Actions alone cannot show an executed end-to-end flow. No signed local or Onyx
calls were attempted. The alternative tests exercise the realm VM and balances;
the simulator only illustrates selected behavior. Missing public repo, funded
signers and deployment are honest Park handoff limits, not fixed deployment.

## Verification

- `scripts/check.sh` → check.log: fmt/lint clean, 12 named PASS, client syntax,
  ALL CHECKS PASSED.
- Fresh `git clone --no-hardlinks` of 0a0c0d0 to
  `/tmp/tavernshift-wave2-loop3-fxehcg5p`; socket-blocked `gno test ./...`
  → fresh-offline.log, exit 0. Runtime realm/client/scripts were unchanged.
- Corrected quickstart test in that clone:
  `GNOROOT=/home/hatch/gno-src ~/.gno/bin/gno test -v -run TestFullShiftFlow .`
  → judge-flow.log, explicit PASS. Earlier empty selection retained in log.
- `python3 evidence/wave2-loop3/smoke.py` → gnodev.txt; 200 for all three
  pages, 19 Actions cards, 20 exports in Source. Temporary process/home removed.
- `python3 evidence/wave2-loop2/audit.py` → audit.txt: 16 board functions,
  14 writes, 20 exports; eight seed calls traced with stubs, never gnokey.
- `python3 evidence/wave2-loop2/verify_fixture.py /tmp` → verify-fixture.txt:
  46 PASS / 0 FAIL; missing card and missing counts rejected. Fetches stubbed.
- `git diff --check` clean. Cliché search over README, docs and frontend found
  none of the listed phrases. No new screenshot/video was produced.

## Full current-document number audit

numeric-inventory.txt lists every numeric line in README, all docs and frontend.
Historical PHASE2 entries remain unchanged; this record supersedes old counts.
Dates, judging weights and prize statements retain their existing research
attribution: this task did not revalidate external competition rules. Section
numbers, example IDs/amounts, ports, recording times and retry budgets are
instructions/examples, not observed chain results.

| Claims checked | Source / result |
|---|---|
| 12 tests; 16 board functions; 14 writes; 20 exports; 19 cards | check.log, audit.txt, gnodev.txt; frontend stale 11 fixed |
| Realm size | 856 lines now; stale README ~430 removed to avoid recurring drift |
| 7 days; strict expiry boundary; 6000ugnot refund | claimExpiry, ReclaimShift and TestClaimExpiry; full tests pass |
| 72 hours | autoCompleteAfter and strict After guard; only claimed/proof-bearing shifts; disputed escrow has no timeout |
| 100/completion + earned/100 + tips/10 − 50/dispute; floor zero | ReputationScore uses integer division; README clarified |
| +25/shared tag; max 8 tags, 20 chars/tag, 120 total | realm constants and WorkerMatchScore; suggestion advisory |
| Min reward 1000; min tip 100; name 64, details 500, proof 280; 500 shifts | realm constants agree |
| Hash 64 hex; HTTP/HTTPS/IPFS/note alternatives | validateProof; README now includes HTTP; no hash-only payout claim |
| Seed: 8 calls, 1 agent, 2 shifts, 1 open/1 done, 5000 earned, 700 tipped, score 220/match 245 | Stub audit + formula; DEPLOY manual seed now includes skills/tagged opening |
| After recorded #2: 2 done, 8000 earned, 1400 tipped | Seed plus 3000 completion and 700 tip; conditional on pristine seed |
| Client gas 2000000 / fee 2000; worker seed 8000, poster seed 16700 | client + 4 calls per role; GNOKEY worker budget corrected |
| Deploy gas 100000000, fee 1000000, deposit 20000000, balance threshold 25000000 | scripts/deploy.sh agrees |
| Actions gas 1000000000 / fee 1000000 | Installed gnoweb command-builder defaults, already recorded in Loop 2; not measured execution cost |
| 10:00 KST = 01:00 UTC, 2:30 script under 3 minutes | Arithmetic consistent; estimates/recording targets, not a recorded video |

Copy read-through used one reader: a judge asking how a changelog agent finds
work. Submission copy now makes a concrete claim about the 25-point match bonus,
then names proof and expiry constraints. This was a textual read-through, not an
audio recording. Removed absolute escrow/identity claims, live-video claims,
and simulator equivalence claims. No generated promotional visuals are used.
