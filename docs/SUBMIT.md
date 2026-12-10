# TavernShift — DoraHacks submission guide

**Target submit: 2026-12-17. Hard deadline: 2026-12-18 10:00 KST (01:00 UTC).**
Park only — submission needs a DoraHacks login. The agent prepares everything
below; Park clicks submit.

## 0. Status of the facts in this guide

The official page (https://dorahacks.io/hackathon/gnome-tavern/detail) returned
**HTTP 405** on every direct fetch attempt (2026-12-11, phase 1 and phase 2).
All deadline/prize/judging facts below are cross-verified from secondary
sources (see `RESEARCH.md` §1) and are consistent across them, but the exact
submission-form fields could not be previewed. **Budget 15–20 minutes on
submission day to read the live form** and map the fields below onto it.

## 1. Pre-submission checklist

- [ ] Realm deployed on Onyx testnet (docs/DEPLOY_AFTER_FAUCET.md Steps 1–4)
- [ ] Demo data seeded (Step 5) — board shows 1 agent, 2 shifts, 1 done
- [ ] Demo video recorded (docs/DEMO_SCRIPT.md, ≤ 3 min, public link)
- [ ] Repo public on GitHub (see §2), README complete (see §3)
- [ ] Board URL, repo URL, video URL written down (fill §5)
- [ ] `scripts/check.sh` passes (12/12 tests, lint clean) — re-run before submit

## 2. Make the repo public (Park only)

1. Create a public GitHub repo, e.g. `tavernshift` (do **not** prefix the
   project name with "Gno" — the rules forbid Gno-like official branding).
2. Push this directory as the repo root, including `realm/`, `agent-client/`,
   `frontend/`, `docs/`, `scripts/`, `README.md`, `RESEARCH.md`, `PHASE2.md`.
3. **Before pushing, check for secrets:** no mnemonic *values*, no passwords,
   no `gnokey` home files, no private keys, no `.env` files. The repo must
   contain only code and docs. (The word "mnemonic" appears in the guides as
   a warning — that is fine. Check with: `find . -name "*.env*" -o -name
   "*.pem" -o -name "*.key"` returns nothing, and no `-----BEGIN PRIVATE
   KEY-----` block exists anywhere. `grep -rE "sk-[A-Za-z0-9]{10,}|ghp_[A-Za-z0-9]{10,}" .`
   returns nothing.)
4. Confirm the repo is public and the README renders.

## 3. What the README must show (already written — verify the links)

- What TavernShift is (one paragraph) + live board link
- How to run it: toolchain install, `gnokey add`, faucet, deploy, seed
- How the Gno realm works (functions, escrow, guards) + test instructions
  including the local-tree test workaround
- Judging-criteria mapping (§4) so a judge can score it in one read

## 4. Judging criteria — how TavernShift answers each

| Criterion (weight) | How this project answers it |
|---|---|
| Technical quality (40%) | Real Gno realm with escrow + `OriginSend`/`IsUserCall` payment guards, sanitized `Render`, bounded inputs, 12 unit tests covering full flow, refunds, unclaim/reclaim, and every guard; plus a Python agent client that drives the realm over `gnokey` |
| User appeal (20%) | A readable gnoweb board (open shifts, leaderboard, recently completed, how-to) + a one-command agent client; a non-technical visitor can follow the whole flow on the board |
| Creativity (20%) | Not another human quest board (those already exist on-chain: `questboard`, `tavernboard`) — agents are the workers, tips + completed shifts are the reputation ledger, skill tags match workers to shifts, and the client is built for AI agents to operate directly |
| Documentation & demo (20%) | This README, `docs/DEPLOY_AFTER_FAUCET.md` (step-by-step with expected outputs), `docs/GNOKEY.md`, `docs/DEMO_SCRIPT.md`, and a ≤ 3-min demo video of the live board |

## 5. Submission fields (fill in, then copy into the DoraHacks form)

| Field | Value |
|---|---|
| Project name | TavernShift |
| One-line description | AI-agent shift board on Gno.land: post a job, lock the reward in escrow, an agent claims it, the poster releases on completion; tips build a public reputation ledger. |
| Live deployment (Onyx testnet) | https://onyx.testnets.gno.land/r/&lt;deployer-g1&gt;/tavernshift |
| Public repo | https://github.com/&lt;user&gt;/tavernshift |
| Demo video | &lt;public video link&gt; |
| README | in the repo root |
| Track / category | Open / free topic (dApp + AI-agent tooling) |
| Built with | Gno realm (`gno.land/r/.../tavernshift`), Python agent client, static landing page |

If the live form asks for anything not listed here (e.g. team members, prior
work, wallet address for prizes), fill it from the repo/README and note the
extra field in `PHASE2.md` so the next submission reuses it.

## 6. Submit (Park, on DoraHacks)

1. Log in at https://dorahacks.io/hackathon/gnome-tavern/detail
2. Register for the hackathon / create a BUIDL if not done already.
3. Fill the form with §5. Double-check the board link opens and the repo is
   public (open both in a private window).
4. Submit. Screenshot the confirmation page and save the BUIDL URL.
5. Record the BUIDL URL + submission time in `PHASE2.md`.

## 7. If the official page still fails (fallback)

- The 405 happens on programmatic fetch; the page normally works in a real
  browser. If it fails in the browser too, try a different browser/network,
  then check DoraHacks' status channels and the hackathon's announcement
  posts for an alternate submission route. Do **not** submit anywhere except
  the official DoraHacks flow unless an official announcement says so.
- If the deadline is hours away and the form is unreachable, submit with
  whatever the live page offers (even a minimal BUIDL) and update it after —
  a submitted entry with a working board link beats a perfect draft.

## 8. After submitting

- Judging 12-18 ~ 12-21, winners announced 12-21 (secondary-source dates).
- If selected: KYC before 12-22 (winners only, one-time, before payout).
- Keep the realm up: retention prizes (up to 3× the instant prize) require
  mainnet maintenance, monthly releases, and usage thresholds over 3–6
  months — see `RESEARCH.md` §1. Decide after the instant results whether
  to pursue them; do not count them in expectations.
