"""Command line interface for the AXIOM demonstrator.

    python -m axiom_app demo [--scenario honest|inflated|duplicate]
    python -m axiom_app serve [--port 8000]
    python -m axiom_app check FILE.json
    python -m axiom_app --version
"""

from __future__ import annotations

import argparse
import json
import sys

from . import __version__
from .demo import Demo
from .policy import check_cert, derive


def run_demo(scenario: str) -> int:
    d = Demo()
    d.propose(scenario)
    d.approve("1")
    d.approve("2")
    d.commit()
    d.bypass()
    st = d.state()
    print("AXIOM demo — scenario:", scenario)
    for line in st["log"]:
        print("  " + line)
    print("  ledger:", st["monitor"]["ledger"])
    print("  audit :", st["monitor"]["audit"])
    print("  consumed ids:", st["monitor"]["consumed_ids"])
    return 0


def _atom(a):
    return (a[0], tuple(a[1]))


def run_check(path: str) -> int:
    """Check a certificate from a JSON file.

    Format: {"facts": [[pred, [args]], ...],
             "rules": [[head_pred, [head_vars], [[pred, [vars]], ...]], ...],
             "cert":  [[[pred, [args]], ["fact"]],
                       [[pred, [args]], ["rule", rule_index, {"0": 7}]]]}
    """
    with open(path, "r", encoding="utf-8") as fh:
        data = json.load(fh)
    facts = [_atom(a) for a in data["facts"]]
    rules = [(h, tuple(hv), [(p, tuple(bv)) for p, bv in body])
             for h, hv, body in data["rules"]]
    cert = []
    for atom, just in data["cert"]:
        if just[0] == "rule":
            cert.append((_atom(atom), ("rule", int(just[1]),
                                       {int(k): int(v) for k, v in just[2].items()})))
        else:
            cert.append((_atom(atom), ("fact",)))
    ok = check_cert(facts, rules, cert)
    print("accepted" if ok is not None else "rejected")
    if ok is not None:
        print("closure size:", len(derive(facts, rules)))
    return 0 if ok is not None else 1


def main(argv=None) -> int:
    p = argparse.ArgumentParser(prog="axiom_app", description=__doc__,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--version", action="version", version=f"axiom_app {__version__}")
    sub = p.add_subparsers(dest="cmd")

    d = sub.add_parser("demo", help="run a scripted release walkthrough")
    d.add_argument("--scenario", default="honest")

    s = sub.add_parser("serve", help="start the local web demo")
    s.add_argument("--port", type=int, default=8000)
    s.add_argument("--host", default="127.0.0.1")

    c = sub.add_parser("check", help="check a certificate given as JSON")
    c.add_argument("file")

    args = p.parse_args(argv)
    if args.cmd == "demo":
        return run_demo(args.scenario)
    if args.cmd == "check":
        return run_check(args.file)
    if args.cmd == "serve":
        from .server import serve
        serve(host=args.host, port=args.port)
        return 0
    p.print_help()
    return 0


if __name__ == "__main__":
    sys.exit(main())
