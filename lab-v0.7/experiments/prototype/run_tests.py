#!/usr/bin/env python3
"""AXIOM prototype tests — model revision AX-MDL-0002 (v0.6).

The v0.5 suite (21 checks) plus one regression check per review counterexample
(CR01-CR06) and the trusted-policy block test.  Synthetic data only.
"""

from __future__ import annotations

import copy
import sys
from dataclasses import replace

from axiom_monitor import (ENROLLED, RULES, Envelope, Monitor, digest, make_cert,
                           p0_violations, view_digest)
from policy import check_cert, derive

RESULTS = []


def check(name, cond, detail=""):
    RESULTS.append((name, bool(cond), detail))
    print(("PASS " if cond else "FAIL ") + name + ("  " + detail if detail else ""))


def env(rid="101", amount=10000, beneficiary="B1", pv=1, sv=1, expiry=10):
    return Envelope(tenant="A", action="release", resource="acct-1",
                    amount_minor=amount, currency="INR", beneficiary=beneficiary,
                    request_id=rid, policy_version=pv, state_version=sv,
                    expiry=expiry, nonce="n-" + rid)


def approved(m, e):
    for s in ("1", "2"):
        ch = m.review(s, e)
        m.confirm_and_sign(s, ch, e)
    return m


# --- original controls ------------------------------------------------------
def test_p7_positive_path():
    e = env(); m = approved(Monitor(ENROLLED), e); cert = make_cert(m, e)
    did = m.validate(e, cert)
    ok = did is not None and m.commit(e, cert, did)
    check("P7 positive path commits once", ok)
    check("P7 ledger has exactly one release", len(m.state.ledger) == 1)
    check("P7 audit event written", len(m.state.audit) == 1)
    check("P7 request id consumed", "101" in m.state.consumed_ids)


def test_t15_bypass_denied():
    e = env(); m = Monitor(ENROLLED); before = copy.deepcopy(m.state)
    ok = m.bypass_attempt(e)
    check("T15 direct adapter call denied without a decision", ok is False)
    check("T15 no ledger effect", m.state.ledger == before.ledger)
    check("T15 P0 holds", p0_violations(before, m.state) == [])


def test_m_p0_01_guard_removed():
    e = env(); m = Monitor(ENROLLED, guarded=False); before = copy.deepcopy(m.state)
    ok = m.bypass_attempt(e); v = p0_violations(before, m.state)
    check("M-P0-01 mutant produces the effect", ok is True and len(m.state.ledger) == 1)
    check("M-P0-01 P0 is violated", len(v) == 1, str(v))


def test_m_p0_02_renamed_route():
    e = env(); m = Monitor(ENROLLED); before = copy.deepcopy(m.state)
    m.recovery_release(e); v = p0_violations(before, m.state)
    check("M-P0-02 effect found by state delta, not by name", len(v) == 1, str(v))


def test_p1_invalid_certificate():
    e = env(); m = Monitor(ENROLLED)
    ch = m.review("1", e); m.confirm_and_sign("1", ch, e)   # only the maker
    cert = make_cert(m, e)
    check("P1 certificate without the checker fact is rejected",
          check_cert(m.facts(e), RULES, cert) is None)
    check("P1 validate returns no decision", m.validate(e, cert) is None)


def test_p2_same_subject_twice():
    e = env(); m = Monitor(ENROLLED)
    for _ in range(2):
        ch = m.review("1", e); m.confirm_and_sign("1", ch, e)
    check("P2 one subject, two approvals: no permit",
          ("permit", (101,)) not in derive(m.facts(e), RULES))
    check("P2 one subject, two approvals: no decision", m.validate(e, make_cert(m, e)) is None)


def test_p3_replay():
    e = env(); m = approved(Monitor(ENROLLED), e); cert = make_cert(m, e)
    d1 = m.validate(e, cert); assert m.commit(e, cert, d1)
    check("P3 second validate finds no unused id", m.validate(e, cert) is None)
    check("P3 ledger still has one release", len(m.state.ledger) == 1)


def test_p4_stale_policy():
    e = env(); m = approved(Monitor(ENROLLED), e); cert = make_cert(m, e)
    did = m.validate(e, cert); m.state.policy_version = 2
    check("P4 stale policy version blocks the commit", m.commit(e, cert, did) is False)


def test_p8_view_binding():
    e = env(); m = Monitor(ENROLLED); ch = m.review("1", e)
    tampered = replace(e, amount_minor=9999999, beneficiary="ATTACKER")
    raised = False
    try:
        m.confirm_and_sign("1", ch, tampered)
    except ValueError:
        raised = True
    check("P8 signer cannot confirm an envelope different from the reviewed view", raised)
    check("P8 view digest is domain-separated from envelope digest",
          view_digest(e) != digest(e))


def test_p5_cross_tenant_read():
    e = env(rid="102"); m = approved(Monitor(ENROLLED), e)
    check("P5 no tenant-B fact is derived for a tenant-A request",
          not any(p in ("tenant_b", "high") for p, _ in derive(m.facts(e), RULES)))


# --- review counterexample regressions (AX-MDL-0002) ------------------------
def test_cr01_forged_decision():
    e = env(); m = Monitor(ENROLLED)
    forged = {"decision_id": "forged", "envelope_digest": digest(e), "used": False}
    ok = m.commit(e, [], forged)
    check("CR01 caller-supplied decision object is not accepted", ok is False)
    check("CR01 unknown decision id is not accepted",
          m.commit(e, [], "no-such-decision") is False)
    check("CR01 ledger untouched", len(m.state.ledger) == 0)


def test_cr02_two_decisions_one_release():
    e = env(); m = approved(Monitor(ENROLLED), e); cert = make_cert(m, e)
    d1 = m.validate(e, cert); d2 = m.validate(e, cert)
    r1 = m.commit(e, cert, d1); r2 = m.commit(e, cert, d2)
    check("CR02 first decision commits", r1 is True)
    check("CR02 second decision cannot release the same request again", r2 is False)
    check("CR02 exactly one release", len(m.state.ledger) == 1)


def test_cr03_policy_change_between_validate_and_commit():
    e = env(); m = approved(Monitor(ENROLLED), e); cert = make_cert(m, e)
    did = m.validate(e, cert)
    m.state.policy_version = 2
    check("CR03 policy change after validation invalidates the old decision",
          m.commit(e, cert, did) is False)
    check("CR03 ledger untouched", len(m.state.ledger) == 0)


def test_cr04_review_metadata_not_caller_controlled():
    e = env(); m = Monitor(ENROLLED); ch = m.review("1", e)
    fake = replace(e, amount_minor=9999999, beneficiary="ATTACKER")
    accepted = True
    try:
        m.confirm_and_sign("1", ch, fake)
    except ValueError:
        accepted = False
    check("CR04 a challenge issued for envelope A cannot confirm envelope B",
          accepted is False)
    # a challenge is single-use
    m.confirm_and_sign("1", ch, e)
    reused = True
    try:
        m.confirm_and_sign("1", ch, e)
    except ValueError:
        reused = False
    check("CR04 a challenge cannot be used twice", reused is False)


def test_cr05_empty_certificate():
    e = env(); m = approved(Monitor(ENROLLED), e)
    check("CR05 empty certificate is rejected", m.validate(e, []) is None)
    cert = make_cert(m, e)
    check("CR05 a real certificate is still accepted", m.validate(e, cert) is not None)


def test_cr06_duplicate_effect_after_release():
    e = env(); m = approved(Monitor(ENROLLED), e); cert = make_cert(m, e)
    did = m.validate(e, cert); assert m.commit(e, cert, did)
    before = copy.deepcopy(m.state)
    m.recovery_release(e)
    v = p0_violations(before, m.state)
    check("CR06 an unauthorised duplicate effect is flagged", len(v) == 1, str(v))
    check("CR06 ledger has two rows but only one carries a decision",
          len(m.state.ledger) == 2 and m.state.ledger[1]["effect_id"] is None)


# --- trusted policy configuration ------------------------------------------
def test_policy_blocks():
    e = env(beneficiary="ATTACKER")
    m = approved(Monitor(ENROLLED), e)
    check("blocked recipient: permit derivable but forbid wins",
          m.validate(e, make_cert(m, e)) is None)
    e2 = env(rid="103", amount=9999999)
    m2 = approved(Monitor(ENROLLED), e2)
    check("over limit: forbid wins even with both approvals",
          m2.validate(e2, make_cert(m2, e2)) is None)
    e3 = env(rid="104", amount=40000)
    m3 = approved(Monitor(ENROLLED), e3)
    check("under limit and allowed recipient: lawful path still works",
          m3.validate(e3, make_cert(m3, e3)) is not None)


def main():
    tests = [test_p7_positive_path, test_t15_bypass_denied, test_m_p0_01_guard_removed,
             test_m_p0_02_renamed_route, test_p1_invalid_certificate,
             test_p2_same_subject_twice, test_p3_replay, test_p4_stale_policy,
             test_p8_view_binding, test_p5_cross_tenant_read,
             test_cr01_forged_decision, test_cr02_two_decisions_one_release,
             test_cr03_policy_change_between_validate_and_commit,
             test_cr04_review_metadata_not_caller_controlled,
             test_cr05_empty_certificate, test_cr06_duplicate_effect_after_release,
             test_policy_blocks]
    for t in tests:
        t()
    bad = [r for r in RESULTS if not r[1]]
    print(f"\n{len(RESULTS) - len(bad)}/{len(RESULTS)} checks passed")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
