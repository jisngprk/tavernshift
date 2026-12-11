# Wave 2 Loop 1 — 2026-12-11

Escrow reproduction result: no fix needed in `realm/tavernshift.gno`.
The test runner did need a fix: v1.8.0 expected standard libraries under
missing `/__w/gno/gno`. `scripts/check.sh` now selects the installed source
via `GNOROOT` without creating a privileged symlink.

Starting HEAD: `47ed6f917e6dafce63cec56db3efe11122d9a108`.
Initial status: only untracked `PLAN-RERUN.md`; left unchanged.
Toolchain: `gno version: v1.8.0`. Commands below ran from the repository
root unless a `cd` says otherwise. Each log captures stdout and stderr.

| Run | Command | Exit / evidence |
|---|---|---|
| Original escrow reproduction | `export PATH="$HOME/.gno/bin:$PATH"; cd realm; gno test -v -run 'TestProofGuards\|TestUnclaimAndReclaim\|TestClaimExpiry' .` | 1; `escrow-baseline.log`: missing stdlib, 14 build errors, 0 test errors |
| Existing escrow tests, source path corrected | `export PATH="$HOME/.gno/bin:$PATH"; export GNOROOT="$HOME/gno-src"; cd realm; gno test -v -run 'TestProofGuards\|TestUnclaimAndReclaim\|TestClaimExpiry' .` | 0; `escrow-existing.log`: 3 PASS |
| Separate clone baseline | `git clone --no-hardlinks --quiet . /tmp/tavernshift-wave2-loop1`; then `export PATH="$HOME/.gno/bin:$PATH"; cd /tmp/tavernshift-wave2-loop1/realm; gno test ./...` | 1; `fresh-baseline.log`: same missing stdlib |
| Full checks after script and boundary-test changes | `scripts/check.sh` | 0; `check.log`: 12 PASS, fmt/lint/client syntax pass, `ALL CHECKS PASSED` |
| Separate copy offline after changes | Command below | 0; `fresh-offline.log`: `ok . 10.13s` |

The baseline checkout contains only committed files. Before the final
separate-copy run, these two uncommitted files were copied into it:

```sh
cp realm/tavernshift_test.gno /tmp/tavernshift-wave2-loop1/realm/
cp scripts/check.sh /tmp/tavernshift-wave2-loop1/scripts/
export PATH="$HOME/.gno/bin:$PATH"
export GNOROOT="$HOME/gno-src"
cd /tmp/tavernshift-wave2-loop1/realm
python3 /home/hatch/workspace/hackathons/gnome-tavern/evidence/wave2-loop1/offline.py gno test ./...
```

`offline.py` loads an inherited Linux seccomp filter denying `socket` and
`socketpair`, checks that socket creation returns ENETUNREACH, then execs
Gno. Network namespaces (`unshare -Urn`) and strace were unavailable in
this sandbox (uid_map read-only / ptrace denied); seccomp succeeded.
The installed standard library is a prerequisite; no repo files were
copied into the Gno source tree. No TLS fetch failure occurred after the
stdlib correction.

`TestProofGuards` rejects a poster cancelling a claimed shift.
`TestUnclaimAndReclaim` releases the worker's claim, clears proof and claim
timestamps, and lets a second worker claim and complete it.
`TestClaimExpiry` asserts the seven-day deadline and a real poster refund.
Its new boundary assertions reject 1 ns before and exactly at expiry,
leaving both balances and claimed status unchanged; 1 ns after expiry
refunds 6000ugnot and closes the shift. The VM clock is fixed, so the test
moves the stored deadline around `time.Now()`; it does not simulate seven
days of live blocks. These assertions extend an existing test: total 12.

`count-audit.txt` lists 12 test declarations and 16 board function checks.
`check.log` independently contains 12 PASS lines. README and DEPLOY test
counts agree; VERIFY_AFTER_DEPLOY contains no numeric test/function count
claim. The DEPLOY claim that tests require running inside the Gno tree was
stale and is corrected. Historical PHASE2 entries remain unchanged.

No realm implementation changes, commits, pushes, account actions,
faucet, gnokey, deployment, or live verification calls were performed.
