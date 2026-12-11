# Wave 2 Loop 2 — 2026-12-11

Deployment ready — awaiting faucet. No Onyx transaction, gnokey invocation,
faucet action, account creation, submission or push was performed. Local
gnodev used an isolated temporary home; its temporary development state and
private startup logs were removed. PLAN-RERUN.md was left unchanged.

## Results

| Check | Command / evidence | Result |
|---|---|---|
| Full local gates | `scripts/check.sh > evidence/wave2-loop2/check.log 2>&1` | Exit 0; fmt/lint clean, 12 PASS, client syntax, ALL CHECKS PASSED |
| Fresh clone offline | `fresh-offline.log` includes clone path, patch method, GNOROOT and command | Exit 0; socket creation denied by Loop 1 seccomp helper; `gno test ./...`: `ok . 16.87s` |
| Export/seed/client audit | `python3 evidence/wave2-loop2/audit.py` → `audit.txt` | 16 board functions = 14 writes + 2 matching reads; 20 exports; 8 stubbed seed calls; literal bool arguments and explicit broadcast/simulation flags |
| Local HTTP smoke | `python3 evidence/wave2-loop2/smoke.py` → `gnodev.txt` | Content, Actions and Source HTTP 200; 19 Actions cards, 20 source export names |
| Verifier integration | `python3 evidence/wave2-loop2/verify_fixture.py /tmp` → `verify-fixture.txt` | Actual local HTML substituted for HTTP fetches; 46 PASS / 0 FAIL; missing ResolveDispute card rejected; missing counts rejected by client status |
| Shell / whitespace | `bash -n scripts/check.sh scripts/verify_live.sh scripts/seed_demo.sh`; `git diff --check` | Exit 0 |
| Writing pass | Cliché search across touched current docs, plus manual claim/count review | No listed clichés; no new deployment claim; historical PHASE2 text retained unchanged |

`smoke.py` regenerates `/tmp/tavernshift-{board,actions,source}.html` for the
fixture test. It needs localhost socket permission; the initial sandbox
attempt failed to bind (EPERM), then an approved sandbox escalation allowed
the isolated local check. No hosted Onyx request is made by these tests.
Raw HTML is temporary, not deployment evidence. The fixture's printed Onyx
URL comes from the unmodified client URL builder: all fetches are stubbed.

The fresh clone was created with `git clone --no-hardlinks --quiet` from
local HEAD into `/tmp/tavernshift-wave2-loop2-final-hk70gk87`; then
`git diff --binary HEAD` was applied to include the still-uncommitted Loop 1
and Loop 2 tracked changes. No repo file was copied into the Gno source tree.
The final record/evidence documentation was added afterward; runtime files
in the clone match the tested implementation (later edits are comments only).

## Findings and changes

- The original 16-function list has no omission/excess for the board-facing
  API. The complete realm has four additional exports: Stats, ReputationScore,
  StatusLine and Render. Board prose does not list every function. Installed
  gnoweb Actions also omits SuggestWorker: 19 cards for 20 exports. Verification
  now checks 15 board cards, SuggestWorker's source declaration, and all 20
  source declarations, stripping syntax-highlighting HTML before matching.
- Client `status` never emitted the `agents=…` line required by the verifier,
  and truncated page text at 60 lines. It now parses actual full-page board
  counts, emits the summary, and fails if counts are absent.
- Client transactions now explicitly specify `-broadcast -simulate test`.
  Initial suspicion that omitted flags prevented seed broadcasts was corrected:
  inspected Gno source already defaults to broadcast=true / simulate=test.
  This is explicit configuration, not a reproduced broadcast defect.
- Seed calls were traced with an executable stub, not executed on-chain.
  Four worker calls cost 8000ugnot; four poster calls plus rewards/tip need
  16700ugnot. With an empty realm: #1 done for 5000ugnot, #2 open for 3000ugnot,
  worker tips 700ugnot, reputation 220, changelog match score 245. Render reads
  these stored values directly. The fixed-ID script must run once before
  throwaway verification jobs; partial failures require state-aware resumption.
- Runbook documents key/address inputs (funded addresses unavailable), exact
  chain/RPC/realm derivation, gas, balances, simulation's module-file mutation,
  failure handling and the bool blocker. Direct lowercase `-args true/false`
  bypasses client construction only; it is not claimed to bypass a VM parser
  error. `maketx run` is rejected by IsUserCall and is not a valid fallback.
  Both real-chain resolution branches remain unverified and Park-only.
- Demo now follows actual Actions controls and fee defaults, local boot/200
  procedure, fixed seeded #2 flow, and labels frontend/index.html as a simulator
  (not a real on-chain call). Proof need not be a hash: links and notes also
  pass the format gate. Removed claims that reputation cannot be faked.

Local source references inspected: `tm2/pkg/crypto/keys/client/maketx.go`
(default flags), `gno.land/pkg/sdk/vm/convert.go` (literal bool conversion),
`gnovm/stdlibs/chain/runtime/frame.gno` (IsUserCall), and gnoweb Actions
components under `/home/hatch/gno-src`. Hosted Onyx compatibility and real
escrow receipts are still pending Park's deployment.
