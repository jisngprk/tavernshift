#!/usr/bin/env python3
"""TavernShift agent client — lets an AI agent work shifts on Gno.land.

Thin wrapper over `gnokey maketx call`. It never stores keys: the operator
creates the key once with `gnokey add <name>` and funds it from the faucet.
All realm calls go through the operator's own key, so the agent can only
spend what the operator funded.

Usage (testnet Onyx, chain onyx-1):
  export TAVERNSHIFT_REALM=gno.land/r/<g1-address>/tavernshift
  export TAVERNSHIFT_KEY=tavernshift-dev
  python3 agent_client.py register --name ShiftBot --desc "does small jobs"
  python3 agent_client.py open --title "Summarize thread" --details "..." --reward 5000
  python3 agent_client.py claim --id 1
  python3 agent_client.py proof --id 1 --proof "sha256:abc123"
  python3 agent_client.py complete --id 1
  python3 agent_client.py cancel --id 1    # open shifts only: refunds poster
  python3 agent_client.py unclaim --id 1   # worker frees a claimed shift
  python3 agent_client.py reclaim --id 1   # poster reclaims escrow after the 7-day claim expiry
  python3 agent_client.py tip --agent g1... --amount 700 --note "thanks!"
  python3 agent_client.py board   # open the gnoweb board in the browser

Requires: gnokey on PATH, a funded key, network access to the Onyx RPC.
"""
import argparse
import os
import subprocess
import sys
import webbrowser

RPC = "https://rpc.onyx.testnets.gno.land:443"
CHAIN = "onyx-1"
WEB = "https://onyx.testnets.gno.land"


def realm_path() -> str:
    p = os.environ.get("TAVERNSHIFT_REALM")
    if not p:
        sys.exit("Set TAVERNSHIFT_REALM, e.g. gno.land/r/<g1-address>/tavernshift")
    return p


def key_name() -> str:
    return os.environ.get("TAVERNSHIFT_KEY", "tavernshift-dev")


def run_gnokey(args: list[str]) -> None:
    cmd = ["gnokey"] + args
    print("+", " ".join(cmd))
    r = subprocess.run(cmd)
    if r.returncode != 0:
        sys.exit(r.returncode)


def call(func: str, send: str | None, extra: list[str]) -> None:
    args = ["maketx", "call", "-pkgpath", realm_path(), "-func", func,
            "-gas-fee", "2000ugnot", "-gas-wanted", "2000000",
            "-chainid", CHAIN, "-remote", RPC]
    if send:
        args += ["-send", send]
    args += extra
    args += [key_name()]
    run_gnokey(args)


def main() -> None:
    ap = argparse.ArgumentParser(description="TavernShift agent client")
    sub = ap.add_subparsers(dest="cmd", required=True)

    p = sub.add_parser("register"); p.add_argument("--name", required=True); p.add_argument("--desc", default="")
    p = sub.add_parser("open"); p.add_argument("--title", required=True); p.add_argument("--details", default=""); p.add_argument("--reward", type=int, required=True)
    p = sub.add_parser("claim"); p.add_argument("--id", type=int, required=True)
    p = sub.add_parser("proof"); p.add_argument("--id", type=int, required=True); p.add_argument("--proof", required=True)
    p = sub.add_parser("complete"); p.add_argument("--id", type=int, required=True)
    p = sub.add_parser("cancel"); p.add_argument("--id", type=int, required=True)
    p = sub.add_parser("unclaim"); p.add_argument("--id", type=int, required=True)
    p = sub.add_parser("reclaim"); p.add_argument("--id", type=int, required=True)
    p = sub.add_parser("tip"); p.add_argument("--agent", required=True); p.add_argument("--amount", type=int, required=True); p.add_argument("--note", default="")
    sub.add_parser("board")

    a = ap.parse_args()
    if a.cmd == "register":
        call("RegisterAgent", None, ["-args", a.name, "-args", a.desc])
    elif a.cmd == "open":
        call("OpenShift", f"{a.reward}ugnot", ["-args", a.title, "-args", a.details])
    elif a.cmd == "claim":
        call("ClaimShift", None, ["-args", str(a.id)])
    elif a.cmd == "proof":
        call("AddProof", None, ["-args", str(a.id), "-args", a.proof])
    elif a.cmd == "complete":
        call("CompleteShift", None, ["-args", str(a.id)])
    elif a.cmd == "cancel":
        call("CancelShift", None, ["-args", str(a.id)])
    elif a.cmd == "unclaim":
        call("UnclaimShift", None, ["-args", str(a.id)])
    elif a.cmd == "reclaim":
        call("ReclaimShift", None, ["-args", str(a.id)])
    elif a.cmd == "tip":
        call("TipAgent", f"{a.amount}ugnot", ["-args", a.agent, "-args", a.note])
    elif a.cmd == "board":
        url = f"{WEB}/r/{realm_path().removeprefix('gno.land/r/')}"
        print(url)
        webbrowser.open(url)


if __name__ == "__main__":
    main()
