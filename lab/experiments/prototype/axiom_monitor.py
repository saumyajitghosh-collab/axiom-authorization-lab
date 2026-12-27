#!/usr/bin/env python3
"""AXIOM synthetic reference monitor — prototype for model revision AX-MDL-0001.

Synthetic only: no network, no real funds, no real credentials.
This is a research prototype: it is tested, not refined.  It mirrors the
Lean model in proofs/lean/Axiom/Policy.lean (same fragment: finite, typed,
function-free, nonrecursive positive Datalog with an independently
evaluated forbid) and the transition inventory T01-T20 of
specifications/TRANSITION_INVENTORY.md in a small subset.
"""

from __future__ import annotations

import hashlib
import json
from dataclasses import dataclass, replace, asdict
from typing import Dict, List, Optional, Sequence, Set, Tuple

Atom = Tuple[str, Tuple[int, ...]]          # ground atom: (pred, args)
Rule = Tuple[str, Tuple[int, ...], List[Tuple[str, Tuple[int, ...]]]]  # head pred, head vars, body


# ----------------------------------------------------------------------------
# Policy fragment (D01): finite, typed, function-free, nonrecursive Datalog
# ----------------------------------------------------------------------------

def derive(facts: Sequence[Atom], rules: Sequence[Rule]) -> Set[Atom]:
    """Least fixed point (oracle, not the checker)."""
    out = set(facts)
    changed = True
    while changed:
        changed = False
        snapshot = list(out)
        for head_pred, head_vars, body in rules:
            for env in _match(body, snapshot):
                a = (head_pred, tuple(env[v] for v in head_vars))
                if a not in out:
                    out.add(a)
                    changed = True
    return out


def _match(body, out):
    """Yield variable assignments making every body atom in `out`."""
    def rec(i, env):
        if i == len(body):
            yield dict(env)
            return
        pred, vars_ = body[i]
        for p, args in out:
            if p != pred or len(args) != len(vars_):
                continue
            new = dict(env)
            ok = True
            for v, val in zip(vars_, args):
                if v in new and new[v] != val:
                    ok = False
                    break
                new[v] = val
            if ok:
                yield from rec(i + 1, new)
    yield from rec(0, {})


def check_cert(facts: Sequence[Atom], rules: Sequence[Rule],
               cert: Sequence[Tuple[Atom, Tuple]]) -> Optional[Set[Atom]]:
    """Certificate checker: a list of (atom, justification) in topological order.

    justification is ("fact",) or ("rule", rule_index, substitution dict).
    Returns the accepted atom set, or None if any entry is rejected.
    Mirrors `check` in proofs/lean/Axiom/Policy.lean.
    """
    acc: Set[Atom] = set(facts)
    for atom, just in cert:
        if just[0] == "fact":
            if atom not in facts:
                return None
        elif just[0] == "rule":
            _, idx, sub = just
            if idx >= len(rules):
                return None
            head_pred, head_vars, body = rules[idx]
            if atom != (head_pred, tuple(sub[v] for v in head_vars)):
                return None
            for pred, vars_ in body:
                if (pred, tuple(sub[v] for v in vars_)) not in acc:
                    return None
        else:
            return None
        acc.add(atom)
    return acc


# ----------------------------------------------------------------------------
# Envelope and digests (A05 canonical encoding)
# ----------------------------------------------------------------------------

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
    # domain-separated from digest(e) (SR-03)
    return hashlib.sha256(("AXIOM-VIEW-v1:" + render(e)).encode()).hexdigest()


# ----------------------------------------------------------------------------
# Monitor state
# ----------------------------------------------------------------------------

@dataclass
class State:
    ledger: List[Tuple[str, int, str]]          # (request_id, amount_minor, beneficiary)
    consumed_ids: Set[str]
    approvals: Dict[str, List[dict]]            # envelope digest -> approval records
    audit: List[dict]
    policy_version: int
    state_version: int
    clock: int
    decisions: List[dict]


class Monitor:
    """A tiny deterministic reference monitor for the synthetic demonstrator."""

    def __init__(self, enrolled: Dict[str, dict], guarded: bool = True):
        # enrolled: subject -> {"keys": {key_id: "public"}, "role": "maker"|"checker", "active": bool}
        self.enrolled = enrolled
        self.guarded = guarded                      # M-P0-01 sets this False (mutant)
        self.state = State(ledger=[], consumed_ids=set(), approvals={}, audit=[],
                           policy_version=1, state_version=1, clock=0, decisions=[])
        self._challenge: Dict[str, str] = {}

    # -- T03 / T20: trusted review, confirmation and approval -----------------
    def review(self, subject: str, env: Envelope) -> dict:
        ch = hashlib.sha256(f"{subject}:{digest(env)}:{self.state.clock}".encode()).hexdigest()
        self._challenge[ch] = subject
        return {"subject": subject, "challenge": ch, "view_digest": view_digest(env),
                "envelope_digest": digest(env), "view_schema": "v1"}

    def confirm_and_sign(self, subject: str, review: dict, shown: Envelope) -> dict:
        """The signer signs what the trusted view rendered (`shown`)."""
        if self._challenge.get(review["challenge"]) != subject:
            raise ValueError("unknown challenge")
        if view_digest(shown) != review["view_digest"]:
            raise ValueError("displayed envelope differs from reviewed view")
        if digest(shown) != review["envelope_digest"]:
            raise ValueError("signed bytes differ from reviewed bytes")
        appr = {"subject": subject, "role": self.enrolled[subject]["role"],
                "envelope_digest": digest(shown), "view_digest": view_digest(shown),
                "view_schema": "v1", "challenge": review["challenge"]}
        self.state.approvals.setdefault(digest(shown), []).append(appr)
        return appr

    # -- policy facts from the trusted snapshot (never from the request) -----
    def _facts(self, env: Envelope) -> List[Atom]:
        d = digest(env)
        apprs = self.state.approvals.get(d, [])
        facts: List[Atom] = [("release", (int(env.request_id),))]
        for a in apprs:
            subj = int(a["subject"])
            if a["role"] == "maker":
                facts.append(("maker", (subj, int(env.request_id))))
            if a["role"] == "checker":
                facts.append(("checker", (subj, int(env.request_id))))
            facts.append(("active", (subj,)))
        subs = sorted({int(a["subject"]) for a in apprs})
        for i in range(len(subs)):
            for j in range(len(subs)):
                if i != j:
                    facts.append(("distinct", (subs[i], subs[j])))
        if env.policy_version == self.state.policy_version:
            facts.append(("current_policy", (int(env.request_id), env.policy_version)))
        if env.state_version == self.state.state_version:
            facts.append(("current_state", (int(env.request_id), env.state_version)))
        if env.request_id not in self.state.consumed_ids:
            facts.append(("unused", (int(env.request_id),)))
        if self.state.clock <= env.expiry:
            facts.append(("fresh", (int(env.request_id),)))
        return facts

    RULES: List[Rule] = [
        # Permit(r) :- release(r), maker(m,r), checker(c,r), distinct(m,c),
        #              active(m), active(c), fresh(r), unused(r),
        #              current_policy(r,v), current_state(r,v)
        ("permit", (0,), [("release", (0,)), ("maker", (1, 0)), ("checker", (2, 0)),
                          ("distinct", (1, 2)), ("active", (1,)), ("active", (2,)),
                          ("fresh", (0,)), ("unused", (0,)),
                          ("current_policy", (0, 3)), ("current_state", (0, 4))]),
        ("forbid", (0,), [("blocked_recipient", (0,))]),
    ]

    # -- T04: validation, and the decision record -----------------------------
    def validate(self, env: Envelope, cert: Sequence[Tuple[Atom, Tuple]]) -> Optional[dict]:
        facts = self._facts(env)
        closure = derive(facts, self.RULES)
        goal = ("permit", (int(env.request_id),))
        if check_cert(facts, self.RULES, cert) is None or goal not in closure:
            return None
        if ("forbid", (int(env.request_id),)) in closure:
            return None
        dec = {"decision_id": hashlib.sha256(
                    f"decision:{digest(env)}:{self.state.clock}".encode()).hexdigest(),
               "envelope_digest": digest(env), "used": False}
        self.state.decisions.append(dec)
        return dec

    # -- T05: commit ----------------------------------------------------------
    def commit(self, env: Envelope, cert, decision: Optional[dict]) -> bool:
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

    # -- T15: direct adapter invocation (the bypass attempt) ------------------
    def bypass_attempt(self, env: Envelope, decision: Optional[dict] = None) -> bool:
        """An untrusted caller invokes the ledger adapter directly.

        guarded: the adapter requires an unused, envelope-bound decision
        (the P0 guard).  M-P0-01 removes this guard.
        """
        if self.guarded:
            if decision is None or decision["used"] or decision["envelope_digest"] != digest(env):
                return False
            decision["used"] = True
        self.state.ledger.append((env.request_id, env.amount_minor, env.beneficiary))
        self.state.consumed_ids.add(env.request_id)
        return True

    # -- T12: recovery route that also writes the ledger (M-P0-02) ------------
    def recovery_release(self, env: Envelope) -> bool:
        """A second, differently named path to the same effect (mutant M-P0-02)."""
        self.state.ledger.append((env.request_id, env.amount_minor, env.beneficiary))
        return True


def effects(before: State, after: State) -> List[Tuple[str, str]]:
    """Independent effect enumeration E: from state deltas, not transition names."""
    out: List[Tuple[str, str]] = []
    n0, n1 = len(before.ledger), len(after.ledger)
    for i in range(n0, n1):
        out.append(("ledger_release", after.ledger[i][0]))
    return out


def has_decision_for(after: State, request_id: str) -> bool:
    return any(d["envelope_digest"] for d in after.decisions) and any(
        e["request_id"] == request_id for e in after.audit)
