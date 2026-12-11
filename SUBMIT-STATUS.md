# TavernShift submission status — 2026-12-11

Local preparation complete after three review passes. Onyx deployment and
submission are not complete.

| Item | Evidence / state |
|---|---|
| Local verification | `bash scripts/check.sh`: exit 0; 12/12 PASS; fmt/lint clean; Python syntax PASS |
| Local commits | baseline `7c90171`; reports `a1fc7eb`; demo/handoff `2291878` |
| Demo | `demo/tavernshift-demo.mp4`: ffprobe **72.000000 s**, 1280×720 H.264, 72 frames at 1 fps; encode/probe/full decode exit 0 |
| GitHub | Correct origin; no push; empty public repo + PAT required |
| Onyx / live demo | Blocked on Park keys + faucet hCaptcha; bool calls unverified |

Verification used `GNOROOT=$HOME/gno-src` and PATH including `$HOME/.gno/bin`.
Gno test reported `ok . 23.72s`; all 12 named tests passed. No code defect
was found. Tree scan found zero `*.env*`, `*.pem`, `*.key` files and zero
credential-value pattern matches (GitHub/OpenAI prefixes or private-key blocks).

Video uses real local Content/Actions screenshots (HTTP 200) and browser
simulator screenshots; it is a silent captioned slideshow, **not live Onyx
footage**. See [narration/limits](demo/NARRATION.md), [probe](demo/ffprobe.json),
and [three-pass evidence](evidence/submit-prep/README.md).

Per Park's handoff, no GitHub credential exists in Secure Vault; push is
blocked until supplied. Vault inventory could not be independently inspected
in this session. No account creation, payment, submission or push occurred.

## Park deployment checklist

1. Privately create testnet-only keys with `gnokey add tavernshift-dev` and
   `gnokey add tavernshift-worker`; keep mnemonic/password values offline and
   out of files/chat. Use `gnokey list` to identify two distinct public addresses.
2. **PARK ONLY:** fund both addresses on Onyx at https://faucet.gno.land and
   solve hCaptcha personally. The agent cannot solve it; this blocks deployment.
3. Follow [runbook Steps 0–1](docs/DEPLOY_AFTER_FAUCET.md): set PATH,
   GNOROOT, key names, addresses, RPC, chain and realm; run `bash scripts/check.sh`.
   Verify poster ≥25,000,000ugnot and worker ≥8,000ugnot; reserve extra for verification.
4. Run `bash scripts/deploy.sh --simulate`; inspect the module-path edit and
   successful simulation. Then Park runs `bash scripts/deploy.sh --broadcast`;
   retain successful receipt/hash and verify the empty board.
5. Run `bash scripts/seed_demo.sh` **once on the empty realm**, before test calls.
   Expect eight receipts, 1 agent, 2 shifts (1 open, 1 done), earned 5000,
   tips 700, reputation 220, match score 245. Stop on partial failure; do not rerun blindly.
6. Run `bash scripts/verify_live.sh`, client `status`, and
   [live-call checks](docs/VERIFY_AFTER_DEPLOY.md), including both bool resolution
   branches and balances on separate disposable shifts. Record the actual board
   URL and receipts; then capture the seeded Onyx demo.

Full key instructions: [GNOKEY](docs/GNOKEY.md). No Park key creation, faucet,
signed application calls or Onyx deployment occurred. Local gnodev used
disposable development accounts, then its temporary home was deleted.

After deployment, Park creates/pushes the public repo, records/uploads the
seeded Onyx demonstration and submits by **2026-12-17**, before the hard
deadline **2026-12-18 10:00 KST**. Exact creation/push commands, form fields,
URLs and the 405 browser workaround: [BROWSER-HANDOFF.md](BROWSER-HANDOFF.md).
