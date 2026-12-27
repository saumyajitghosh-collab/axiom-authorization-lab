"""Reproduce review counterexamples CR07-CR10 against the frozen v0.7 prototype.

Run from the repository root:
    python3 lab-v0.8/experiments/evidence/AX-MDL-0004/cr_reproduce_v08.py
The import path points at lab-v0.7/experiments/prototype (the code under review).
"""
import copy
import sys
from dataclasses import replace

sys.path.insert(0, "lab-v0.7/experiments/prototype")
import axiom_monitor as M  # noqa: E402


def env(rid="101", action="release", amount=10000, beneficiary="B1"):
    return M.Envelope(tenant="A", action=action, resource="acct-1",
                      amount_minor=amount, currency="INR", beneficiary=beneficiary,
                      request_id=rid, policy_version=1, state_version=1,
                      expiry=10, nonce="n-" + rid)


def approved(m, e):
    for s in ("1", "2"):
        ch = m.review(s, e)
        m.confirm_and_sign(s, ch, e)
    return m


def cert_for(m, e):
    return M.make_cert(m, e)


out = []

# CR07 - recovery path is a normal, callable method on the monitor
m = M.Monitor(M.ENROLLED)
e = env()
callable_normal = hasattr(m, "recovery_release")
before = copy.deepcopy(m.state)
ok = m.recovery_release(e) if callable_normal else False
v = M.p0_violations(before, m.state)
out.append(("CR07", callable_normal and ok and len(v) == 1,
            f"Monitor.recovery_release callable={callable_normal}; ledger={len(m.state.ledger)}; p0_violations={v}"))

# CR08 - two effects carrying the same newly consumed decision pass the checker
m = M.Monitor(M.ENROLLED)
e = env()
approved(m, e)
cert = cert_for(m, e)
did = m.validate(e, cert)
before = copy.deepcopy(m.state)          # decision issued, not yet consumed
# a transition that consumes the one decision and writes two effects with the same id
after = copy.deepcopy(before)
after.decisions[did].status = "consumed"
after.ledger.append({"effect_id": did, "request_id": "101", "amount_minor": 10000, "beneficiary": "B1"})
after.ledger.append({"effect_id": did, "request_id": "101", "amount_minor": 10000, "beneficiary": "B1"})
after.audit.append({"effect_id": did, "kind": "release", "request_id": "101", "decision_id": did})
v = M.p0_violations(before, after)
out.append(("CR08", len(v) == 0,
            f"two effects with effect_id={did[:8]}...: p0_violations={v} (expected empty = missed)"))

# CR09 - a checker deactivated after validation can still authorise the release
m = M.Monitor(M.ENROLLED)
e = env()
approved(m, e)
cert = cert_for(m, e)
did = m.validate(e, cert)
m.enrolled["2"]["active"] = False          # deactivate the checker after validation
ok = m.commit(e, cert, did)
out.append(("CR09", ok, f"checker active=False after validate; commit={ok}; ledger={len(m.state.ledger)}"))

# CR10 - unsupported action with a negative amount
e2 = env(rid="102", action="transfer", amount=-500)
m = M.Monitor(M.ENROLLED)
approved(m, e2)
cert2 = cert_for(m, e2)
did2 = m.validate(e2, cert2)
ok = did2 is not None and m.commit(e2, cert2, did2)
out.append(("CR10", ok, f"action=transfer amount=-500: validate={'id' if did2 else 'None'}; commit={ok}"))

for name, vulnerable, detail in out:
    print(f"{name}: {'REPRODUCED (vulnerable)' if vulnerable else 'not reproduced'} — {detail}")
print("reproduced:", sum(1 for _, v, _ in out if v), "/", len(out))
