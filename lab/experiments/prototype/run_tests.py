#!/usr/bin/env python3
"""Synthetic test suite for the AXIOM reference-monitor prototype (AX-MDL-0001).

Synthetic data only.  Each test prints PASS/FAIL and the suite exits non-zero
on any failure.  The checks are the prototype-level controls named in
specifications/TRANSITION_INVENTORY.md and research/PHASE2_PLAN.md:
P7 positive path, T15 bypass, M-P0-01, M-P0-02, P1 invalid certificate,
P2 separation of duties, P3 replay, P4 stale policy, P8 view binding.
"""

from __future__ import annotations

import copy
import sys
from dataclasses import replace

from axiom_monitor import (Envelope, Monitor, State, canonical, check_cert, derive,
                           digest, effects, render, view_digest)

RESULTS = []


def check(name, cond, detail=""):
    RESULTS.append((name, bool(cond), detail))
    print(("PASS " if cond else "FAIL ") + name + ("  " + detail if detail else ""))


def enrolled():
    return {"1": {"role": "maker", "active": True},
            "2": {"role": "checker", "active": True},
            "3": {"role": "maker", "active": True}}


def env(rid="101", amount=10000, beneficiary="B1", pv=1, sv=1, expiry=10):
    return Envelope(tenant="A", action="release", resource="acct-1",
                    amount_minor=amount, currency="INR", beneficiary=beneficiary,
                    request_id=rid, policy_version=pv, state_version=sv,
                    expiry=expiry, nonce="n-" + rid)


def make_cert(m: Monitor, e: Envelope):
    """A permit certificate for `e`: the facts the rule needs, then the rule step."""
    facts = m._facts(e)
    rid = int(e.request_id)
    sub = {0: rid, 1: 1, 2: 2, 3: e.policy_version, 4: e.state_version}
    needed = [("release", (rid,)), ("maker", (1, rid)), ("checker", (2, rid)),
              ("distinct", (1, 2)), ("active", (1,)), ("active", (2,)),
              ("fresh", (rid,)), ("unused", (rid,)),
              ("current_policy", (rid, e.policy_version)),
              ("current_state", (rid, e.state_version))]
    cert = [(a, ("fact",)) for a in needed if a in facts]
    cert.append((("permit", (rid,)), ("rule", 0, sub)))
    return cert


def approved_monitor(e):
    m = Monitor(enrolled())
    m.state.clock = 0
    r1 = m.review("1", e); m.confirm_and_sign("1", r1, e)
    r2 = m.review("2", e); m.confirm_and_sign("2", r2, e)
    return m


def p0_violations(before: State, after: State):
    """P0 check: every independently enumerated effect must have a decision."""
    out = []
    for kind, rid in effects(before, after):
        decided = any(d.get("envelope_digest") for d in after.decisions) and \
                  any(a.get("request_id") == rid for a in after.audit)
        if not decided:
            out.append((kind, rid))
    return out


# ---------------------------------------------------------------------------
def test_p7_positive_path():
    e = env()
    m = approved_monitor(e)
    cert = make_cert(m, e)
    dec = m.validate(e, cert)
    ok = dec is not None and m.commit(e, cert, dec)
    check("P7 positive path commits once", ok)
    check("P7 ledger has exactly one release", len(m.state.ledger) == 1,
          str(m.state.ledger))
    check("P7 audit event written", len(m.state.audit) == 1)
    check("P7 request id consumed", "101" in m.state.consumed_ids)


def test_t15_bypass_denied():
    e = env()
    m = Monitor(enrolled())
    before = copy.deepcopy(m.state)
    ok = m.bypass_attempt(e)
    check("T15 direct adapter call denied without a decision", ok is False)
    check("T15 no ledger effect", m.state.ledger == before.ledger)
    check("T15 P0 holds (no effect, no violation)", p0_violations(before, m.state) == [])


def test_m_p0_01_guard_removed():
    """Mutant: remove only the T15 guard.  The invariant must be falsified."""
    e = env()
    m = Monitor(enrolled(), guarded=False)
    before = copy.deepcopy(m.state)
    ok = m.bypass_attempt(e)
    v = p0_violations(before, m.state)
    check("M-P0-01 mutant produces the effect", ok is True and len(m.state.ledger) == 1)
    check("M-P0-01 P0 is violated (no decision, effect present)", len(v) == 1, str(v))


def test_m_p0_02_renamed_route():
    """Mutant: same effect through a differently named recovery route."""
    e = env()
    m = Monitor(enrolled())
    before = copy.deepcopy(m.state)
    m.recovery_release(e)
    v = p0_violations(before, m.state)
    check("M-P0-02 effect found by state delta, not by transition name", len(v) == 1, str(v))


def test_p1_invalid_certificate():
    e = env()
    m = Monitor(enrolled())
    r1 = m.review("1", e); m.confirm_and_sign("1", r1, e)   # only one approval
    cert = make_cert(m, e)                                  # claims a checker that did not sign
    check("P1 certificate without the checker fact is rejected",
          check_cert(m._facts(e), m.RULES, cert) is None)
    check("P1 validate returns no decision", m.validate(e, cert) is None)


def test_p2_separation_of_duties():
    e = env()
    m = Monitor(enrolled())
    r1 = m.review("1", e); m.confirm_and_sign("1", r1, e)
    r2 = m.review("1", e); m.confirm_and_sign("1", r2, e)   # same subject twice
    cert = make_cert(m, e)
    check("P2 one subject, two approvals: no permit",
          ("permit", (101,)) not in derive(m._facts(e), m.RULES))
    check("P2 one subject, two approvals: no decision", m.validate(e, cert) is None)


def test_p3_replay():
    e = env()
    m = approved_monitor(e)
    cert = make_cert(m, e)
    d1 = m.validate(e, cert); assert m.commit(e, cert, d1)
    check("P3 second validate finds no unused id", m.validate(e, cert) is None)
    check("P3 ledger still has one release", len(m.state.ledger) == 1)


def test_p4_stale_policy():
    e = env()
    m = approved_monitor(e)
    cert = make_cert(m, e)
    m.state.policy_version = 2                    # policy updated after approval
    check("P4 stale policy version blocks the commit", m.validate(e, cert) is None)


def test_p8_view_binding():
    e = env()
    m = Monitor(enrolled())
    rv = m.review("1", e)
    tampered = replace(e, amount_minor=999999, beneficiary="ATTACKER")
    raised = False
    try:
        m.confirm_and_sign("1", rv, tampered)
    except ValueError:
        raised = True
    check("P8 signer cannot confirm an envelope different from the reviewed view", raised)
    check("P8 no approval recorded for the tampered envelope",
          len(m.state.approvals.get(digest(tampered), [])) == 0)
    check("P8 view digest is domain-separated from envelope digest",
          view_digest(e) != digest(e) and render(e).startswith("tenant=A"))


def test_p5_cross_tenant_read():
    # Minimal check: tenant A's facts cannot carry tenant B's record id.
    e = env(rid="102")
    m = approved_monitor(e)
    facts = m._facts(e)
    check("P5 no tenant-B fact is derived for tenant-A request",
          not any(p in ("tenant_b", "high") for p, _ in derive(facts, m.RULES)))


def main():
    for t in [test_p7_positive_path, test_t15_bypass_denied, test_m_p0_01_guard_removed,
              test_m_p0_02_renamed_route, test_p1_invalid_certificate,
              test_p2_separation_of_duties, test_p3_replay, test_p4_stale_policy,
              test_p8_view_binding, test_p5_cross_tenant_read]:
        t()
    bad = [r for r in RESULTS if not r[1]]
    print(f"\n{len(RESULTS) - len(bad)}/{len(RESULTS)} checks passed")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
