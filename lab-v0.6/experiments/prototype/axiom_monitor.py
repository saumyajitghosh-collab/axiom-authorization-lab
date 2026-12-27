"""AXIOM synthetic reference monitor — model revision AX-MDL-0002 (v0.6).

Successor to the AX-MDL-0001 prototype.  Changes made in response to the
independent review (CR01-CR06) and the trusted-policy point:

  CR01  commit takes a *decision id*, never caller-supplied decision contents;
        the record must exist in monitor state and be unused.
  CR02  a decision can be consumed once; commit re-checks the unused request id
        and consumes decision + id + ledger + audit in one step.
  CR03  commit re-validates at the linearisation point: current policy and
        state version, freshness, unused id, permit and forbid, from the
        current snapshot - not from an earlier validation.
  CR04  the review record is stored by the monitor against the challenge; the
        caller passes only the challenge and the envelope it displayed.  A
        challenge is single-use.
  CR05  validate requires the Permit goal to be in the *accepted certificate*
        accumulator, not only in the closure.
  CR06  P0 checking is one-to-one: every new ledger effect must carry the id
        of a decision consumed in that transition and exactly one audit event.

Also: over_limit and blocked_recipient facts come from trusted configuration
and feed independent forbid rules, so an approved-but-disallowed transfer is
denied.

Synthetic only: no network, no real funds, no real credentials.
"""

from __future__ import annotations

import copy
import hashlib
import json
from dataclasses import asdict, dataclass
from typing import Dict, List, Optional, Sequence, Set, Tuple

from policy import Atom, Cert, Rule, check_cert, derive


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
    return (f"tenant={e.tenant} action={e.action} resource={e.resource} "
            f"amount_minor={e.amount_minor} currency={e.currency} "
            f"beneficiary={e.beneficiary} request_id={e.request_id} "
            f"policy_version={e.policy_version} state_version={e.state_version} "
            f"expiry={e.expiry}")


def view_digest(e: Envelope) -> str:
    return hashlib.sha256(("AXIOM-VIEW-v1:" + render(e)).encode()).hexdigest()


@dataclass
class Decision:
    id: str
    envelope_digest: str
    request_id: str
    status: str = "issued"          # "issued" | "consumed"


@dataclass
class State:
    ledger: List[dict]
    consumed_ids: Set[str]
    approvals: Dict[str, List[dict]]
    audit: List[dict]
    decisions: Dict[str, Decision]
    policy_version: int
    state_version: int
    clock: int


RULES: List[Rule] = [
    ("permit", (0,), [("release", (0,)), ("maker", (1, 0)), ("checker", (2, 0)),
                      ("distinct", (1, 2)), ("active", (1,)), ("active", (2,)),
                      ("fresh", (0,)), ("unused", (0,)),
                      ("current_policy", (0, 3)), ("current_state", (0, 4))]),
    ("forbid", (0,), [("blocked_recipient", (0,))]),
    ("forbid", (0,), [("over_limit", (0,))]),
]

ENROLLED = {"1": {"role": "maker", "active": True},
            "2": {"role": "checker", "active": True}}


class Monitor:
    def __init__(self, enrolled: Optional[Dict[str, dict]] = None, guarded: bool = True,
                 limit_minor: int = 50000, blocked_recipients: Sequence[str] = ("ATTACKER",)):
        self.enrolled = enrolled or ENROLLED
        self.guarded = guarded                       # M-P0-01 mutant sets False
        self.limit_minor = limit_minor
        self.blocked_recipients = set(blocked_recipients)
        self.state = State(ledger=[], consumed_ids=set(), approvals={}, audit=[],
                           decisions={}, policy_version=1, state_version=1, clock=0)
        self._reviews: Dict[str, dict] = {}

    # -- review (P8): the monitor stores the record; the caller gets a token ---
    def review(self, subject: str, env: Envelope) -> str:
        if subject not in self.enrolled:
            raise ValueError(f"unknown subject {subject!r}")
        ch = hashlib.sha256(
            f"{subject}:{digest(env)}:{view_digest(env)}:{self.state.clock}:{len(self._reviews)}".encode()
        ).hexdigest()
        self._reviews[ch] = {"subject": subject, "envelope_digest": digest(env),
                             "view_digest": view_digest(env), "view_schema": "v1",
                             "used": False}
        return ch

    def confirm_and_sign(self, subject: str, challenge: str, shown: Envelope) -> dict:
        rec = self._reviews.get(challenge)
        if rec is None or rec["subject"] != subject:
            raise ValueError("unknown challenge")
        if rec["used"]:
            raise ValueError("challenge already used")
        if view_digest(shown) != rec["view_digest"] or digest(shown) != rec["envelope_digest"]:
            raise ValueError("displayed envelope differs from the reviewed view")
        rec["used"] = True
        appr = {"subject": subject, "role": self.enrolled[subject]["role"],
                "envelope_digest": rec["envelope_digest"],
                "view_digest": rec["view_digest"], "view_schema": "v1",
                "challenge": challenge}
        self.state.approvals.setdefault(rec["envelope_digest"], []).append(appr)
        return appr

    # -- facts from trusted state, never from the request ---------------------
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
        # trusted policy configuration
        if env.amount_minor > self.limit_minor:
            facts.append(("over_limit", (rid,)))
        if env.beneficiary in self.blocked_recipients:
            facts.append(("blocked_recipient", (rid,)))
        return facts

    def _check(self, env: Envelope, cert: Cert) -> bool:
        """Certificate accepted with the goal in its accumulator, goal in the
        closure, and no forbid derived."""
        facts = self.facts(env)
        acc = check_cert(facts, RULES, cert)
        goal = ("permit", (int(env.request_id),))
        if acc is None or goal not in acc:
            return False
        closure = derive(facts, RULES)
        if goal not in closure:
            return False
        if ("forbid", (int(env.request_id),)) in closure:
            return False
        return True

    # -- validate: issues a decision record ----------------------------------
    def validate(self, env: Envelope, cert: Cert) -> Optional[str]:
        if not self._check(env, cert):
            return None
        did = hashlib.sha256(
            f"decision:{digest(env)}:{self.state.clock}:{len(self.state.decisions)}".encode()
        ).hexdigest()
        self.state.decisions[did] = Decision(id=did, envelope_digest=digest(env),
                                             request_id=env.request_id)
        return did

    # -- commit: re-validates at the linearisation point and consumes ---------
    def commit(self, env: Envelope, cert: Cert, decision_id: Optional[str]) -> bool:
        if not isinstance(decision_id, str):
            return False                               # CR01: ids only, not objects
        d = self.state.decisions.get(decision_id)
        if d is None:                                   # CR01: monitor-issued only
            return False
        if d.status != "issued" or d.envelope_digest != digest(env):
            return False
        if env.request_id in self.state.consumed_ids:  # CR02
            return False
        if not self._check(env, cert):                  # CR03: current snapshot
            return False
        d.status = "consumed"                           # atomic in the model
        self.state.consumed_ids.add(env.request_id)
        self.state.ledger.append({"effect_id": d.id, "request_id": env.request_id,
                                  "amount_minor": env.amount_minor,
                                  "beneficiary": env.beneficiary})
        self.state.audit.append({"effect_id": d.id, "kind": "release",
                                 "request_id": env.request_id, "decision_id": d.id})
        self.state.state_version += 1
        return True

    # -- T15: a direct adapter call with no valid decision --------------------
    def bypass_attempt(self, env: Envelope, decision_id: Optional[str] = None) -> bool:
        if self.guarded:
            return False
        self.state.ledger.append({"effect_id": None, "request_id": env.request_id,
                                  "amount_minor": env.amount_minor,
                                  "beneficiary": env.beneficiary})
        return True

    # -- a second, differently named route to the same effect (M-P0-02) ------
    def recovery_release(self, env: Envelope) -> bool:
        self.state.ledger.append({"effect_id": None, "request_id": env.request_id,
                                  "amount_minor": env.amount_minor,
                                  "beneficiary": env.beneficiary})
        return True


def make_cert(m: Monitor, env: Envelope, maker: str = "1", checker: str = "2") -> Cert:
    facts = m.facts(env)
    rid = int(env.request_id)
    sub = {0: rid, 1: int(maker), 2: int(checker),
           3: env.policy_version, 4: env.state_version}
    need = [("release", (rid,)), ("maker", (int(maker), rid)),
            ("checker", (int(checker), rid)), ("distinct", (int(maker), int(checker))),
            ("active", (int(maker),)), ("active", (int(checker),)),
            ("fresh", (rid,)), ("unused", (rid,)),
            ("current_policy", (rid, env.policy_version)),
            ("current_state", (rid, env.state_version))]
    cert = [(a, ("fact",)) for a in need if a in facts]
    cert.append((("permit", (rid,)), ("rule", 0, sub)))
    return cert


# ---------------------------------------------------------------------------
# P0 checking: one-to-one, per transition (CR06)
# ---------------------------------------------------------------------------

def p0_violations(before: State, after: State) -> List[Tuple[str, str]]:
    """Every new ledger effect must carry the id of a decision consumed in
    this transition, and exactly one audit event with the same effect id."""
    out: List[Tuple[str, str]] = []
    new_effects = after.ledger[len(before.ledger):]
    new_audit = after.audit[len(before.audit):]
    consumed_before = {d.id for d in before.decisions.values() if d.status == "consumed"}
    consumed_now = {d.id for d in after.decisions.values() if d.status == "consumed"} - consumed_before
    for e in new_effects:
        eid = e.get("effect_id")
        if eid is None or eid not in consumed_now:
            out.append(("ledger_release", str(e.get("request_id"))))
            continue
        if sum(1 for a in new_audit if a.get("effect_id") == eid) != 1:
            out.append(("ledger_release_without_audit", str(e.get("request_id"))))
    for did in consumed_now:
        if not any(e.get("effect_id") == did for e in new_effects):
            out.append(("decision_consumed_without_effect", did))
    return out
