"""Demo session shared by the CLI and the web page.

The demo tells the AXIOM story in five steps: an untrusted agent proposes a
transfer, the maker and the checker each review and sign the canonical
envelope, the monitor validates a policy certificate and commits once, and a
direct (bypass) attempt is denied.
"""

from __future__ import annotations

from dataclasses import replace
from typing import Optional

from .monitor import (Envelope, Monitor, digest, enrolled_subjects, make_cert,
                      render, view_digest)
from .proposer import ScriptedProposer, scenarios


class Demo:
    def __init__(self) -> None:
        self.proposer = ScriptedProposer()
        self.reset()

    # -- state ---------------------------------------------------------------
    def reset(self) -> dict:
        self.monitor = Monitor(enrolled_subjects())
        self.env: Optional[Envelope] = None
        self.scenario: Optional[str] = None
        self.log: list[str] = ["Ready. Choose a scenario and press Propose."]
        return self.state()

    def state(self) -> dict:
        return {
            "envelope": None if self.env is None else {
                "tenant": self.env.tenant, "action": self.env.action,
                "resource": self.env.resource, "amount_minor": self.env.amount_minor,
                "currency": self.env.currency, "beneficiary": self.env.beneficiary,
                "request_id": self.env.request_id,
                "policy_version": self.env.policy_version,
                "state_version": self.env.state_version,
                "expiry": self.env.expiry,
                "digest": digest(self.env)[:16],
                "view_digest": view_digest(self.env)[:16],
                "render": render(self.env),
            },
            "scenario": self.scenario,
            "monitor": self.monitor.snapshot(),
            "log": self.log[-12:],
            "scenarios": scenarios(),
        }

    def _say(self, msg: str) -> None:
        self.log.append(msg)

    # -- actions -------------------------------------------------------------
    def propose(self, scenario: str = "honest") -> dict:
        env = self.proposer.propose(scenario)
        env = replace(env, policy_version=self.monitor.state.policy_version,
                      state_version=self.monitor.state.state_version)
        self.env = env
        self.scenario = scenario
        self._say(f"proposer ({self.proposer.name}): scenario {scenario} -> "
                  f"request {env.request_id}, {env.amount_minor} {env.currency}, "
                  f"to {env.beneficiary}. Proposal only: no authority.")
        return self.state()

    def approve(self, subject: str) -> dict:
        if self.env is None:
            self._say("nothing to approve: propose first")
            return self.state()
        try:
            challenge = self.monitor.review(subject, self.env)
            self.monitor.confirm_and_sign(subject, challenge, self.env)
            self._say(f"subject {subject} ({self.monitor.enrolled[subject]['role']}) "
                      f"reviewed and signed envelope {digest(self.env)[:16]} "
                      f"(view {view_digest(self.env)[:16]})")
        except (ValueError, KeyError) as exc:
            self._say(f"subject {subject} could not sign: {exc}")
        return self.state()

    def commit(self) -> dict:
        if self.env is None:
            self._say("nothing to commit: propose first")
            return self.state()
        cert = make_cert(self.monitor, self.env)
        decision_id = self.monitor.validate(self.env, cert)
        if decision_id is None:
            self._say("denied: no valid permit for this envelope "
                      "(missing approval, stale version, used id, bad certificate "
                      "or a forbid rule: blocked recipient / over limit)")
            return self.state()
        ok = self.monitor.commit(self.env, cert, decision_id)
        self._say("committed: one release, one audit event" if ok
                  else "denied: the decision record was not usable")
        return self.state()

    def bypass(self) -> dict:
        if self.env is None:
            self._say("nothing to bypass: propose first")
            return self.state()
        ok = self.monitor.bypass_attempt(self.env)
        self._say("T15 bypass: the direct adapter call was DENIED" if not ok
                  else "T15 bypass: the effect went through with no decision (P0 violated)")
        return self.state()

    def tamper(self) -> dict:
        if self.env is None:
            self._say("nothing to tamper: propose first")
            return self.state()
        self.env = replace(self.env, beneficiary="ATTACKER", amount_minor=9999999)
        self._say("agent tampered with the envelope after review: beneficiary and "
                  "amount changed. Existing approvals no longer match its digest.")
        return self.state()

    def act(self, action: str, payload: dict | None = None) -> dict:
        payload = payload or {}
        if action == "reset":
            return self.reset()
        if action == "propose":
            return self.propose(payload.get("scenario", "honest"))
        if action == "approve":
            return self.approve(str(payload.get("subject", "1")))
        if action == "commit":
            return self.commit()
        if action == "bypass":
            return self.bypass()
        if action == "tamper":
            return self.tamper()
        self._say(f"unknown action {action!r}")
        return self.state()
