"""Reproduce the three v0.8 test gaps against the frozen v0.8 prototype.

Run from the repository root:
    python3 lab-v0.9/experiments/evidence/AX-MDL-0005/gap_reproduce_v09.py
"""
import copy
import sys
from dataclasses import replace

sys.path.insert(0, "lab-v0.8/experiments/prototype")
import axiom_monitor as M  # noqa: E402


def env():
    return M.Envelope(tenant="A", action="release", resource="acct-1", amount_minor=10000,
                      currency="INR", beneficiary="B1", request_id="101",
                      policy_version=1, state_version=1, expiry=10, nonce="n-101")


def approved(m, e):
    for s in ("1", "2"):
        ch = m.review(s, e); m.confirm_and_sign(s, ch, e)
    return m


m = approved(M.Monitor(M.ENROLLED), env())
e = env(); cert = M.make_cert(m, e); did = m.validate(e, cert); m.commit(e, cert, did)
before = copy.deepcopy(m.state)
after = copy.deepcopy(m.state); after.ledger[0]["amount_minor"] = 9999999
gone = copy.deepcopy(m.state); gone.ledger.pop()
print("GAP1 changed amount: p0_violations =", M.p0_violations(before, after),
      "(empty = missed)" if M.p0_violations(before, after) == [] else "(flagged)")
print("GAP2 deleted entry: p0_violations =", M.p0_violations(before, gone),
      "(empty = missed)" if M.p0_violations(before, gone) == [] else "(flagged)")

bad = replace(env(), request_id="abc")
m2 = M.Monitor(M.ENROLLED)
for s in ("1", "2"):
    ch = m2.review(s, bad); m2.confirm_and_sign(s, ch, bad)
try:
    m2.validate(bad, [])
    print("GAP3 invalid request id: denied without exception")
except ValueError as exc:
    print("GAP3 invalid request id: raised ValueError ->", exc)
