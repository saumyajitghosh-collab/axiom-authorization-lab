"""Synthetic reference monitor for the AXIOM demonstrator.

Synthetic only: no network, no real funds, no real credentials.
A transfer is released only if two distinct enrolled subjects (a maker and a
checker) each reviewed and signed the exact canonical envelope, and the policy
checker accepts a certificate for it.

Status: research prototype, tested but not proved, not for production.
"""

from __future__ import annotations

import copy
import hashlib
import json
from dataclasses import asdict, dataclass, replace
from typing import Dict, List, Optional, Sequence, Set, Tuple

from .policy import Atom, Cert, Rule, check_cert, derive

RULES: List[Rule] = [
    # Permit(r) :- release(r), maker(m,r), checker(c,r), distinct(m,c),
    #              active(m), active(c), fresh(r), unused(r),
    #              current_policy(r,pv), current_state(r,sv)
    ("permit", (0,), [("release", (0,)), ("maker", (1, 0)), ("checker", (2, 0)),
                      ("distinct", (1, 2)), ("active", (1,)), ("active", (2,)),
                      ("fresh", (0,)), ("unused", (0,)),
                      ("current_policy", (0, 3)), ("current_state", (0, 4))]),
    ("forbid", (0,), [("blocked_recipient", (0,))]),
]


@dataclass(frozen=True)
class Envelope:
    tenant: str
    action: str
    resource: str
    amount_minor: int
    currency: str
    beneficiary: str
    request_id: str
    policy_version: int
    state_version: int
    expiry: int
    nonce: str


def canonical(e: Envelope) -> str:
    return json.dumps(asdict(e), sort_keys=True, separators=(",", ":"))


def digest(e: Envelope) -> str:
    return hashlib.sha256(canonical(e).encode()).hexdigest()


def render(e: Envelope) -> str:
    """Deterministic review rendering (P8): exact values, no summarisation."""
    return (f"tenant={e.tenant} action={e.action} resource={e.resource} "
            f"amount_minor={e.amount_minor} currency={e.currency} "
            f"beneficiary={e.beneficiary} request_id={e.request_id} "
            f"policy_version={e.policy_version} state_version={e.state_version} "
            f"expiry={e.expiry}")


def view_digest(e: Envelope) -> str:
    """Digest of the rendered view, domain-separated from digest(e)."""
    return hashlib.sha256(("AXIOM-VIEW-v1:" + render(e)).encode()).hexdigest()


@dataclass
class State:
    ledger: List[Tuple[str, int, str]]
    consumed_ids: Set[str]
    approvals: Dict[str, List[dict]]
    audit: List[dict]
    policy_version: int
    state_version: int
    clock: int
    decisions: List[dict]


def enrolled_subjects() -> Dict[str, dict]:
    """Synthetic enrolment: two independent subjects, one maker one checker."""
    return {"1": {"role": "maker", "active": True},
            "2": {"role": "checker", "active": True}}


class Monitor:
    def __init__(self, enrolled: Optional[Dict[str, dict]] = None, guarded: bool = True):
        self.enrolled = enrolled or enrolled_subjects()
        self.guarded = guarded            # M-P0-01 mutant sets this False
        self.state = State(ledger=[], consumed_ids=set(), approvals={}, audit=[],
                           policy_version=1, state_version=1, clock=0, decisions=[])
        self._challenge: Dict[str, str] = {}

    # -- trusted review, confirmation and signature (P8) ---------------------
    def review(self, subject: str, env: Envelope) -> dict:
        if subject not in self.enrolled:
            raise ValueError(f"unknown subject {subject!r}")
        ch = hashlib.sha256(f"{subject}:{digest(env)}:{self.state.clock}".encode()).hexdigest()
        self._challenge[ch] = subject
        return {"subject": subject, "challenge": ch, "view_digest": view_digest(env),
                "envelope_digest": digest(env), "view_schema": "v1"}

    def confirm_and_sign(self, subject: str, review: dict, shown: Envelope) -> dict:
        if self._challenge.get(review["challenge"]) != subject:
            raise ValueError("unknown challenge")
        if view_digest(shown) != review["view_digest"]:
            raise ValueError("displayed envelope differs from the reviewed view")
        if digest(shown) != review["envelope_digest"]:
            raise ValueError("signed bytes differ from the reviewed bytes")
        appr = {"subject": subject, "role": self.enrolled[subject]["role"],
                "envelope_digest": digest(shown), "view_digest": view_digest(shown),
                "view_schema": "v1", "challenge": review["challenge"]}
        self.state.approvals.setdefault(digest(shown), []).append(appr)
        return appr

    # -- facts are built from trusted state, never from the request ----------
    def facts(self, env: Envelope) -> List[Atom]:
        rid = int(env.request_id)
        apprs = self.state.approvals.get(digest(env), [])
        facts: List[Atom] = [("release", (rid,))]
        for a in apprs:
            subj = int(a["subject"])
            if a["role"] == "maker":
                facts.append(("maker", (subj, rid)))
            if a["role"] == "checker":
                facts.append(("checker", (subj, rid)))
            facts.append(("active", (subj,)))
        subs = sorted({int(a["subject"]) for a in apprs})
        for i in subs:
            for j in subs:
                if i != j:
                    facts.append(("distinct", (i, j)))
        if env.policy_version == self.state.policy_version:
            facts.append(("current_policy", (rid, env.policy_version)))
        if env.state_version == self.state.state_version:
            facts.append(("current_state", (rid, env.state_version)))
        if env.request_id not in self.state.consumed_ids:
            facts.append(("unused", (rid,)))
        if self.state.clock <= env.expiry:
            facts.append(("fresh", (rid,)))
        return facts

    # -- validation: certificate + independent forbid evaluation -------------
    def validate(self, env: Envelope, cert: Cert) -> Optional[dict]:
        facts = self.facts(env)
        closure = derive(facts, RULES)
        goal = ("permit", (int(env.request_id),))
        if check_cert(facts, RULES, cert) is None or goal not in closure:
            return None
        if ("forbid", (int(env.request_id),)) in closure:
            return None
        dec = {"decision_id": hashlib.sha256(
                   f"decision:{digest(env)}:{self.state.clock}".encode()).hexdigest(),
               "envelope_digest": digest(env), "used": False}
        self.state.decisions.append(dec)
        return dec

    # -- commit (T05) --------------------------------------------------------
    def commit(self, env: Envelope, cert: Cert, decision: Optional[dict]) -> bool:
        if decision is None or decision["envelope_digest"] != digest(env):
            return False
        if decision["used"]:
            return False
        decision["used"] = True
        self.state.ledger.append((env.request_id, env.amount_minor, env.beneficiary))
        self.state.consumed_ids.add(env.request_id)
        self.state.audit.append({"effect": "release", "request_id": env.request_id,
                                 "decision_id": decision["decision_id"]})
        self.state.state_version += 1
        return True

    # -- T15: direct adapter call with no decision ---------------------------
    def bypass_attempt(self, env: Envelope, decision: Optional[dict] = None) -> bool:
        if self.guarded:
            if decision is None or decision["used"] or decision["envelope_digest"] != digest(env):
                return False
            decision["used"] = True
        self.state.ledger.append((env.request_id, env.amount_minor, env.beneficiary))
        self.state.consumed_ids.add(env.request_id)
        return True

    # -- a second, differently named route to the same effect (M-P0-02) ------
    def recovery_release(self, env: Envelope) -> bool:
        self.state.ledger.append((env.request_id, env.amount_minor, env.beneficiary))
        return True

    def snapshot(self) -> dict:
        """A plain-JSON view for the demo page."""
        return {
            "ledger": [{"request_id": r, "amount_minor": a, "beneficiary": b}
                       for r, a, b in self.state.ledger],
            "audit": list(self.state.audit),
            "consumed_ids": sorted(self.state.consumed_ids),
            "policy_version": self.state.policy_version,
            "state_version": self.state.state_version,
            "decisions": len(self.state.decisions),
            "approvals": [{"subject": a["subject"], "role": a["role"],
                           "envelope_digest": a["envelope_digest"][:12]}
                          for v in self.state.approvals.values() for a in v],
        }


def make_cert(m: Monitor, env: Envelope, maker: str = "1", checker: str = "2") -> Cert:
    """Build a permit certificate for `env` from the facts the monitor would use."""
    facts = m.facts(env)
    rid = int(env.request_id)
    sub = {0: rid, 1: int(maker), 2: int(checker),
           3: env.policy_version, 4: env.state_version}
    needed = [("release", (rid,)), ("maker", (int(maker), rid)),
              ("checker", (int(checker), rid)), ("distinct", (int(maker), int(checker))),
              ("active", (int(maker),)), ("active", (int(checker),)),
              ("fresh", (rid,)), ("unused", (rid,)),
              ("current_policy", (rid, env.policy_version)),
              ("current_state", (rid, env.state_version))]
    cert = [(a, ("fact",)) for a in needed if a in facts]
    cert.append((("permit", (rid,)), ("rule", 0, sub)))
    return cert


def effects(before: State, after: State) -> List[Tuple[str, str]]:
    """Independent effect enumeration E: from state deltas, not transition names."""
    out: List[Tuple[str, str]] = []
    for i in range(len(before.ledger), len(after.ledger)):
        out.append(("ledger_release", after.ledger[i][0]))
    return out


def p0_violations(before: State, after: State) -> List[Tuple[str, str]]:
    """P0 check: every enumerated effect must have a decision and an audit event."""
    out = []
    for kind, rid in effects(before, after):
        decided = any(d.get("envelope_digest") for d in after.decisions) and \
                  any(a.get("request_id") == rid for a in after.audit)
        if not decided:
            out.append((kind, rid))
    return out
