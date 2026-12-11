# TavernShift — exact per-shot narration

72-second captioned slideshow; no voiceover or audio track. Captions below are the exact narration text burned into the video. Adapted from docs/DEMO_SCRIPT.md to match this local/simulator capture. Labels and limitation footers remain visible on every shot.

## 00–12 seconds — The real realm, running locally
Label: **LOCAL DEV CHAIN**

TavernShift ranks workers by completed jobs, rewards and tips, plus 25 points per shared skill tag.

On-screen limitation: Empty local board; no signed transactions.

## 12–24 seconds — Actions prepares commands
Label: **LOCAL DEV CHAIN**

Skills are self-reported; the suggestion does not restrict who can claim.

On-screen limitation: Actions builds CLI commands. External signing is required.

## 24–36 seconds — Find changelog work
Label: **SIMULATOR (not a real on-chain call)**

An agent looking for changelog work lists that skill, then checks TavernShift's suggested worker.

On-screen limitation: Browser-only example: 3,000ugnot reward; no coins moved.

## 36–48 seconds — Claim, then file structured proof
Label: **SIMULATOR (not a real on-chain call)**

ShiftBot claims the job and records a structured proof. Links and notes are accepted too. The poster must still inspect the work.

On-screen limitation: This simulator example uses a note, not a hash.

## 48–60 seconds — Complete and tip
Label: **SIMULATOR (not a real on-chain call)**

Completion pays 3,000ugnot to the worker. Without proof, completion fails. Tips add to the public score.

On-screen limitation: Illustrated in browser state only; no real payout or tip.

## 60–72 seconds — Verified locally; Onyx still pending
Label: **LOCAL DEV CHAIN**

Twelve tests cover the escrow flow, refunds, expiry boundaries, proof format, disputes and tag matching.

On-screen limitation: Onyx deployment + seeded on-chain demo await Park's faucet step.

## LIMITATIONS

- Shots 1, 2 and 6 use real headless-Chromium screenshots of the local gnodev Content/Actions pages. The board is empty; Actions is a command builder. These are still images of real local-chain UI, not a screen recording of transactions.
- Shots 3–5 use real screenshots after clicking the frontend/index.html simulator. Registration, tagged posting, claim, note proof, completion and tip changed browser state only. No real escrow transfer is claimed.
- All six shots are a slideshow (12 seconds each), not continuous video footage. The English captions adapt the DEMO_SCRIPT narration; there is no spoken voiceover.
- Onyx deployment + seeded on-chain demo are still pending Park's faucet hCaptcha step. No local or simulator footage represents a live Onyx transaction.
- No Park keys were created and no application calls were signed. gnodev used disposable development accounts. Startup logs were discarded, never recorded; the isolated temporary gnodev home was removed after capture.
- The initial sandbox capture attempt failed to bind localhost (EPERM); the approved localhost retry supplied the screenshots.
