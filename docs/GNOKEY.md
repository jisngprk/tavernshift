# TavernShift — gnokey setup guide (Park only)

`gnokey` is the Gno key manager: it holds the keys that sign realm
transactions. The agent never creates keys, never sees a mnemonic, and never
signs on Park's behalf unless Park hands over a key name for a specific run.

Prereqs: Gno toolchain v1.8.0 installed (`~/.gno/bin` on PATH — check with
`gno version` / `gnokey version`).

## 1. Create the deployer key

```sh
export PATH="$HOME/.gno/bin:$PATH"
gnokey add tavernshift-dev
gnokey list   # note the g1... address — this is TAVERNSHIFT_ADDRESS
```

- The command prints a **mnemonic (12/24 words)**. Write it down offline and
  keep it private. Anyone with it controls the key.
- This is a **testnet-only key**. Never reuse it for real funds, and never
  share it with a mainnet key.
- `gnokey add` asks for a password. Remember it — every `maketx` prompts for
  it. (If you run the deploy script non-interactively, see §5.)

## 2. Create the worker key (needed for the demo seed)

The demo flow needs **two** keys: the poster cannot claim their own shift, so
the agent/worker must be a different address from the poster.

```sh
gnokey add tavernshift-worker
gnokey list   # note this g1... address too — this is TAVERNSHIFT_WORKER
```

## 3. Fund both keys from the faucet (Park only — hCaptcha)

https://faucet.gno.land — paste each g1 address, select network **Onyx**,
solve the hCaptcha, submit. Do it once per address. Account setup, funding and signed calls remain Park steps for this run.

Verify the funds arrived:

```sh
gnokey query bank/balances/<g1-address> -remote https://rpc.latest.testnets.gno.land:443
# or: -remote https://rpc.onyx.testnets.gno.land:443
```

- The deploy needs roughly **25,000,000ugnot** on the deployer key
  (20,000,000ugnot max storage deposit + ~1,000,000ugnot gas fee + margin).
  If the balance is lower, `scripts/deploy.sh` refuses to broadcast.
- The seed uses four worker transactions at 2000ugnot each: at least
  8000ugnot before additional verification calls. Budget extra for retries.

## 4. If the faucet only funds one address: send funds to the worker key

```sh
gnokey maketx send \
  -send 100000ugnot \
  -to <worker-g1-address> \
  -gas-fee 2000ugnot -gas-wanted 2000000 \
  -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 \
  tavernshift-dev
```

(Flags verified against `gnokey maketx send --help`, 2026-12-11. Always dry-run
with `-simulate only` first if unsure.)

## 5. Password handling for scripts

`gnokey maketx` prompts for the key password interactively. When running
`scripts/deploy.sh` / `scripts/seed_demo.sh` from a terminal, just type it at
each prompt. Do **not** put the password in a file, an env var, or a script,
and do not paste the mnemonic into any chat or file.

## 6. Common errors

| Symptom | Likely cause / fix |
|---|---|
| `key not found` | Wrong key name — check `gnokey list`; key names are case-sensitive |
| Balance shows `0ugnot` | Faucet not done yet, wrong network selected (must be Onyx), or wrong address pasted |
| `insufficient funds` on deploy | Balance below the deposit+fee; fund more from the faucet |
| Fee error mentioning `gnot` | The fee must be in `ugnot` (`-gas-fee 1000000ugnot`), never `gnot` — the chain compares `gnot` against a 0 balance |
| `account not found` / sequence error | Address has never transacted — fund it first, then retry |
| Deploy rejected, no clear reason | Look the tx up at https://gpas.latest.testnets.gno.land |

## 7. What the agent may / may not do

- **May:** run `scripts/deploy.sh --broadcast` and `scripts/seed_demo.sh`
  **only after Park says so** and provides the key names (the key itself stays
  in Park's `gnokey` store).
- **Never:** create keys, read or store mnemonics/passwords, use the faucet,
  or move funds anywhere except the documented deploy/seed steps.
