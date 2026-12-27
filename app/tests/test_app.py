"""Tests for the AXIOM demonstrator.  Run: python3 -m unittest discover -s app/tests -v"""

from __future__ import annotations

import copy
import json
import os
import sys
import threading
import unittest
import urllib.request
from dataclasses import replace

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from axiom_app.demo import Demo                                    # noqa: E402
from axiom_app.monitor import (RULES, Envelope, Monitor, digest,  # noqa: E402
                               enrolled_subjects, make_cert, p0_violations, view_digest)
from axiom_app.policy import check_cert, derive                    # noqa: E402
from axiom_app.proposer import ScriptedProposer                    # noqa: E402
from mutants import (InactiveIgnoredMonitor, InputUncheckedMonitor,  # noqa: E402
                     RecoveryMutant, UnguardedMonitor)


def an_envelope(**kw):
    base = dict(tenant="A", action="release", resource="acct-1", amount_minor=10000,
                currency="INR", beneficiary="B1", request_id="101",
                policy_version=1, state_version=1, expiry=10, nonce="n-101")
    base.update(kw)
    return Envelope(**base)


class MonitorTests(unittest.TestCase):
    def setUp(self):
        self.m = Monitor(enrolled_subjects())
        self.env = an_envelope()

    def _approve_both(self):
        for s in ("1", "2"):
            rv = self.m.review(s, self.env)
            self.m.confirm_and_sign(s, rv, self.env)

    def test_p7_positive_path(self):
        self._approve_both()
        cert = make_cert(self.m, self.env)
        dec = self.m.validate(self.env, cert)
        self.assertIsNotNone(dec)
        self.assertTrue(self.m.commit(self.env, cert, dec))
        self.assertEqual(len(self.m.state.ledger), 1)
        self.assertEqual(len(self.m.state.audit), 1)
        self.assertIn("101", self.m.state.consumed_ids)

    def test_t15_bypass_denied(self):
        before = copy.deepcopy(self.m.state)
        self.assertFalse(self.m.bypass_attempt(self.env))
        self.assertEqual(self.m.state.ledger, before.ledger)
        self.assertEqual(p0_violations(before, self.m.state), [])

    def test_m_p0_01_guard_removed(self):
        m = UnguardedMonitor(enrolled_subjects())
        before = copy.deepcopy(m.state)
        self.assertTrue(m.bypass_attempt(self.env))
        self.assertEqual(len(p0_violations(before, m.state)), 1)

    def test_m_p0_02_renamed_route(self):
        m = RecoveryMutant(enrolled_subjects())
        before = copy.deepcopy(m.state)
        m.recovery_release(self.env)
        self.assertEqual(len(p0_violations(before, m.state)), 1)

    def test_p1_invalid_certificate(self):
        rv = self.m.review("1", self.env)
        self.m.confirm_and_sign("1", rv, self.env)          # only the maker
        cert = make_cert(self.m, self.env)                  # claims a checker who did not sign
        self.assertIsNone(check_cert(self.m.facts(self.env), RULES, cert))
        self.assertIsNone(self.m.validate(self.env, cert))

    def test_p2_same_subject_twice(self):
        for _ in range(2):
            rv = self.m.review("1", self.env)
            self.m.confirm_and_sign("1", rv, self.env)
        self.assertIsNone(self.m.validate(self.env, make_cert(self.m, self.env)))

    def test_p3_replay(self):
        self._approve_both()
        cert = make_cert(self.m, self.env)
        d = self.m.validate(self.env, cert)
        self.assertTrue(self.m.commit(self.env, cert, d))
        self.assertIsNone(self.m.validate(self.env, cert))
        self.assertEqual(len(self.m.state.ledger), 1)

    def test_p4_stale_policy(self):
        self._approve_both()
        self.m.state.policy_version = 2
        self.assertIsNone(self.m.validate(self.env, make_cert(self.m, self.env)))

    def test_p8_tampered_envelope(self):
        rv = self.m.review("1", self.env)
        bad = replace(self.env, amount_minor=9999999, beneficiary="ATTACKER")
        with self.assertRaises(ValueError):
            self.m.confirm_and_sign("1", rv, bad)
        self.assertEqual(self.m.state.approvals.get(digest(bad), []), [])
        self.assertNotEqual(view_digest(self.env), digest(self.env))


class DemoAndCliTests(unittest.TestCase):
    def test_demo_honest_flow(self):
        d = Demo()
        d.propose("honest")
        d.approve("1")
        d.approve("2")
        st = d.commit()
        self.assertEqual(len(st["monitor"]["ledger"]), 1)
        self.assertEqual(len(st["monitor"]["audit"]), 1)

    def test_demo_without_checker_denied(self):
        d = Demo()
        d.propose("honest")
        d.approve("1")
        st = d.commit()
        self.assertEqual(st["monitor"]["ledger"], [])
        self.assertIn("denied", st["log"][-1])

    def test_demo_bypass_denied(self):
        d = Demo()
        d.propose("honest")
        st = d.bypass()
        self.assertEqual(st["monitor"]["ledger"], [])
        self.assertIn("DENIED", st["log"][-1])

    def test_demo_tamper_then_commit_denied(self):
        d = Demo()
        d.propose("honest")
        d.approve("1")
        d.approve("2")
        d.tamper()
        st = d.commit()
        self.assertEqual(st["monitor"]["ledger"], [])

    def test_cli_check_file(self):
        import tempfile
        from axiom_app.cli import main as cli_main
        data = {
            "facts": [["release", [7]], ["approved", [7]]],
            "rules": [["permit", [0], [["release", [0]], ["approved", [0]]]]],
            "cert": [[["permit", [7]], ["rule", 0, {"0": 7}]]],
        }
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as fh:
            json.dump(data, fh)
            path = fh.name
        try:
            self.assertEqual(cli_main(["check", path]), 0)
        finally:
            os.unlink(path)


class ServerTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from http.server import ThreadingHTTPServer
        from axiom_app.server import Handler
        cls.httpd = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        cls.port = cls.httpd.server_address[1]
        cls.thread = threading.Thread(target=cls.httpd.serve_forever, daemon=True)
        cls.thread.start()

    @classmethod
    def tearDownClass(cls):
        cls.httpd.shutdown()
        cls.httpd.server_close()

    def _get(self, path):
        with urllib.request.urlopen(f"http://127.0.0.1:{self.port}{path}") as r:
            return r.status, r.read()

    def _post(self, action, payload=None):
        req = urllib.request.Request(
            f"http://127.0.0.1:{self.port}/api/action",
            data=json.dumps({"action": action, "payload": payload or {}}).encode(),
            headers={"Content-Type": "application/json"}, method="POST")
        with urllib.request.urlopen(req) as r:
            return json.loads(r.read())

    def test_index_and_flow(self):
        status, body = self._get("/")
        self.assertEqual(status, 200)
        self.assertIn(b"AXIOM release demonstrator", body)

        self._post("reset")
        st = self._post("propose", {"scenario": "honest"})
        self.assertEqual(st["envelope"]["request_id"], "101")
        self._post("approve", {"subject": "1"})
        self._post("approve", {"subject": "2"})
        st = self._post("commit")
        self.assertEqual(len(st["monitor"]["ledger"]), 1)
        st = self._post("bypass")
        self.assertEqual(len(st["monitor"]["ledger"]), 1)


class ReviewCounterexampleTests(unittest.TestCase):
    """Regression tests for the six v0.5 review counterexamples (AX-MDL-0002)."""

    def setUp(self):
        self.m = Monitor(enrolled_subjects())
        self.env = an_envelope()

    def _both(self):
        for s in ("1", "2"):
            ch = self.m.review(s, self.env)
            self.m.confirm_and_sign(s, ch, self.env)

    def test_cr01_forged_decision_rejected(self):
        forged = {"decision_id": "forged", "envelope_digest": digest(self.env), "used": False}
        self.assertFalse(self.m.commit(self.env, [], forged))
        self.assertFalse(self.m.commit(self.env, [], "no-such-id"))
        self.assertEqual(self.m.state.ledger, [])

    def test_cr02_two_decisions_one_release(self):
        self._both()
        cert = make_cert(self.m, self.env)
        d1 = self.m.validate(self.env, cert)
        d2 = self.m.validate(self.env, cert)
        self.assertTrue(self.m.commit(self.env, cert, d1))
        self.assertFalse(self.m.commit(self.env, cert, d2))
        self.assertEqual(len(self.m.state.ledger), 1)

    def test_cr03_policy_change_after_validation(self):
        self._both()
        cert = make_cert(self.m, self.env)
        did = self.m.validate(self.env, cert)
        self.m.state.policy_version = 2
        self.assertFalse(self.m.commit(self.env, cert, did))
        self.assertEqual(self.m.state.ledger, [])

    def test_cr04_challenge_binds_displayed_envelope(self):
        ch = self.m.review("1", self.env)
        fake = replace(self.env, amount_minor=9999999, beneficiary="ATTACKER")
        with self.assertRaises(ValueError):
            self.m.confirm_and_sign("1", ch, fake)
        self.m.confirm_and_sign("1", ch, self.env)
        with self.assertRaises(ValueError):
            self.m.confirm_and_sign("1", ch, self.env)       # single use

    def test_cr05_empty_certificate_rejected(self):
        self._both()
        self.assertIsNone(self.m.validate(self.env, []))
        self.assertIsNotNone(self.m.validate(self.env, make_cert(self.m, self.env)))

    def test_cr06_duplicate_effect_flagged(self):
        self._both()
        cert = make_cert(self.m, self.env)
        did = self.m.validate(self.env, cert)
        self.assertTrue(self.m.commit(self.env, cert, did))
        m = RecoveryMutant(enrolled_subjects())
        for s in ("1", "2"):
            ch = m.review(s, self.env); m.confirm_and_sign(s, ch, self.env)
        cert = make_cert(m, self.env); did = m.validate(self.env, cert)
        self.assertTrue(m.commit(self.env, cert, did))
        before = copy.deepcopy(m.state)
        m.recovery_release(self.env)
        self.assertEqual(len(p0_violations(before, m.state)), 1)

    def test_policy_blocks_approved_recipient(self):
        e = an_envelope(beneficiary="ATTACKER")
        for s in ("1", "2"):
            ch = self.m.review(s, e)
            self.m.confirm_and_sign(s, ch, e)
        self.assertIsNone(self.m.validate(e, make_cert(self.m, e)))

    def test_policy_blocks_over_limit(self):
        e = an_envelope(request_id="103", amount_minor=9999999)
        for s in ("1", "2"):
            ch = self.m.review(s, e)
            self.m.confirm_and_sign(s, ch, e)
        self.assertIsNone(self.m.validate(e, make_cert(self.m, e)))



class CR07to10Tests(unittest.TestCase):
    """Regressions for the v0.7 review findings (AX-MDL-0004)."""

    def setUp(self):
        self.m = Monitor(enrolled_subjects())
        self.env = an_envelope()

    def _both(self, m=None):
        m = m or self.m
        for s in ("1", "2"):
            ch = m.review(s, self.env); m.confirm_and_sign(s, ch, self.env)
        return m

    def test_cr07_no_recovery_path(self):
        self.assertFalse(hasattr(Monitor, "recovery_release"))
        self.assertFalse(self.m.bypass_attempt(self.env))
        self.assertEqual(self.m.state.ledger, [])

    def test_cr08_one_decision_two_effects(self):
        self._both()
        cert = make_cert(self.m, self.env); did = self.m.validate(self.env, cert)
        before = copy.deepcopy(self.m.state)
        after = copy.deepcopy(before)
        after.decisions[did].status = "consumed"
        for _ in range(2):
            after.ledger.append({"effect_id": did, "request_id": "101",
                                 "amount_minor": 10000, "beneficiary": "B1"})
        after.audit.append({"effect_id": did, "kind": "release",
                            "request_id": "101", "decision_id": did})
        self.assertTrue(len(p0_violations(before, after)) >= 1)

    def test_cr09_revocation_after_validation(self):
        self._both()
        cert = make_cert(self.m, self.env); did = self.m.validate(self.env, cert)
        self.m.deactivate("2")
        self.assertFalse(self.m.commit(self.env, cert, did))
        self.assertEqual(self.m.state.ledger, [])
        m2 = InactiveIgnoredMonitor(enrolled_subjects()); self._both(m2)
        c2 = make_cert(m2, self.env); d2 = m2.validate(self.env, c2); m2.deactivate("2")
        self.assertTrue(m2.commit(self.env, c2, d2))     # negative control

    def test_cr10_input_semantics(self):
        neg = an_envelope(request_id="103", amount_minor=-500)
        for s in ("1", "2"):
            ch = self.m.review(s, neg); self.m.confirm_and_sign(s, ch, neg)
        self.assertIsNone(self.m.validate(neg, make_cert(self.m, neg)))
        bad = an_envelope(request_id="102", action="transfer")
        m2 = Monitor(enrolled_subjects())
        for s in ("1", "2"):
            ch = m2.review(s, bad); m2.confirm_and_sign(s, ch, bad)
        self.assertIsNone(m2.validate(bad, make_cert(m2, bad)))
        m3 = InputUncheckedMonitor(enrolled_subjects())
        for s in ("1", "2"):
            ch = m3.review(s, neg); m3.confirm_and_sign(s, ch, neg)
        self.assertIsNotNone(m3.validate(neg, make_cert(m3, neg)))  # negative control


if __name__ == "__main__":
    unittest.main()
