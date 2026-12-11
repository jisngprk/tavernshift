# TavernShift — Park browser handoff

Target submit: **2026-12-17**. Recorded hard deadline: **2026-12-18 10:00 KST
(01:00 UTC)**. Reconfirm the live rules and form in the browser.
Nothing has been submitted or published by this preparation run.

## Park-only steps, in order

1. **December 12–13 preferred:** create the two private testnet keys using
   [GNOKEY](docs/GNOKEY.md), then visit https://faucet.gno.land, choose Onyx,
   fund both public addresses and solve hCaptcha yourself. The agent cannot
   solve hCaptcha. Never paste a mnemonic/password into chat or repository files.
2. **By December 16 recommended:** follow the [status checklist](SUBMIT-STATUS.md)
   and [deployment runbook](docs/DEPLOY_AFTER_FAUCET.md): simulate, deploy,
   verify the empty board, seed once, then verify real calls (including bool
   resolution). Explorer: https://onyx.testnets.gno.land.
3. **By December 17:** create the empty public GitHub repository, provide the
   PAT through Secure Vault and push using the commands below. Confirm the
   source and README open in a signed-out browser.
4. **By December 17:** review `demo/tavernshift-demo.mp4` and its
   [limitations](demo/NARRATION.md). It is a captioned local/simulator slideshow.
   Record the verified seeded Onyx flow, upload the appropriate video to a
   publicly viewable host, and retain the public video URL. If the form accepts
   file uploads, select `demo/tavernshift-demo.mp4` only with its limitations clear;
   the local recording is not evidence of an Onyx transaction.
5. **Submit December 17; hard cutoff December 18 10:00 KST:** open
   https://dorahacks.io/hackathon/gnome-tavern/detail in a real browser. Log in
   or register, join the hackathon and create/select the TavernShift BUIDL.
   Map the fields below to the live form, verify all links signed out, and
   personally submit. Save the confirmation screenshot, BUIDL URL and time
   in PHASE2.md. Do not treat a draft/save action as submission confirmation.

## GitHub creation and exact push commands

Per Park's handoff, **no GitHub credential exists in Secure Vault**; push is
blocked until Park supplies a PAT and creates the repository. This session
has no Secure Vault inspection tool, so that inventory was not independently
verified. Never put the PAT in a command, URL, file or chat output.

Browser creation: https://github.com/new → owner `jisngprk` → name
`tavernshift` → **Public** → leave README, .gitignore and license initialization
unchecked → Create repository. Do not create it twice.

Alternatively, if Park already has authenticated GitHub CLI access, create
only the empty repository with:

```bash
gh repo create jisngprk/tavernshift --public
```

After creation and secure credential provisioning, Park runs:

```bash
cd /home/hatch/workspace/hackathons/gnome-tavern
git remote set-url origin https://github.com/jisngprk/tavernshift
git status --short
git log -3 --oneline
git push -u origin main
```

Use an approved Secure Vault credential integration that does not write the
PAT into repository files or plaintext credential storage. If using Git's
private credential prompt, enter username `jisngprk` and the PAT there only;
use `git -c credential.helper= push -u origin main` to disable persistent
credential helpers for that invocation. No token is embedded in these commands. Do not
force-push if Git reports an unexpected remote history.

## Form fields and files

These are the draft mappings from [SUBMIT §5](docs/SUBMIT.md), not a verified
inventory of the live DoraHacks form:

- Project name: **TavernShift**.
- One-line description: Agent work board: changelog skills add 25 match points
  to tip/completion reputation; proof gates payout and expired claims allow
  refunds after 7 days.
- Live deployment: `https://onyx.testnets.gno.land/r/<DEPLOYER_G1>/tavernshift`
  — **placeholder; replace only after verification**.
- Public repo: https://github.com/jisngprk/tavernshift — intended URL;
  creation, push and public accessibility remain pending.
- Demo: `demo/tavernshift-demo.mp4` (local file), plus a **pending public video URL**.
- README: repository-root `README.md`.
- Track/category: Open / free topic (dApp + AI-agent tooling), subject to live options.
- Built with: Gno realm (`gno.land/r/.../tavernshift`), Python agent client,
  browser-only simulator.
- Longer description: copy the draft in SUBMIT §5, updating deployment/receipt
  claims only after verification. Skills/identity are self-declared; proof
  format does not verify work content; disputed escrow has no timeout.

## HTTP 405 caveat

Earlier programmatic fetches returned **HTTP 405**. The documented workaround
is the real browser, where the page normally works; this run has not verified
an authenticated registration or submission flow. Budget **15–20 minutes**
on submission day for the live form. If the real browser also fails, try a
second browser/network and consult official DoraHacks announcements; use only
an officially confirmed alternate route. Never assume a failed request submitted.
