"""Test-only mutants for AX-MDL-0004 (v0.8).  NOT part of the monitor.

Each class removes one safeguard of the monitor to serve as a negative control:
the regression check must fail when the safeguard is gone.  Nothing in
axiom_monitor.py imports this module.
"""

from __future__ import annotations

from axiom_monitor import Monitor, digest


class UnguardedMonitor(Monitor):
    """M-P0-01: the T15 guard removed — a direct adapter call writes the ledger."""

    def bypass_attempt(self, env, decision_id=None):
        self.state.ledger.append({"effect_id": None, "request_id": env.request_id,
                                  "amount_minor": env.amount_minor,
                                  "beneficiary": env.beneficiary})
        return True


class RecoveryMutant(Monitor):
    """M-P0-02: a second, differently named route to the same effect."""

    def recovery_release(self, env):
        self.state.ledger.append({"effect_id": None, "request_id": env.request_id,
                                  "amount_minor": env.amount_minor,
                                  "beneficiary": env.beneficiary})
        return True


class InactiveIgnoredMonitor(Monitor):
    """M-CR09: ignores the enrolment `active` flag when building facts."""

    def facts(self, env):
        facts = super().facts(env)
        for a in self.state.approvals.get(digest(env), []):
            subj = int(a["subject"])
            if ("active", (subj,)) not in facts:
                facts.append(("active", (subj,)))
        return facts


class InputUncheckedMonitor(Monitor):
    """M-CR10: emits the release fact whatever the action or the amount."""

    def facts(self, env):
        facts = super().facts(env)
        if not env.request_id.isdigit():
            return facts
        rid = int(env.request_id)
        if ("release", (rid,)) not in facts:
            facts.append(("release", (rid,)))
        return facts


def p0_violations_v06(before, after):
    """The v0.6 P0 checker (CR08 mutant): it does not check one-to-one."""
    out = []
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


def p0_violations_v08(before, after):
    """The v0.8 P0 checker: no append-only check, no effect/audit field match."""
    out = []
    new_effects = after.ledger[len(before.ledger):]
    new_audit = after.audit[len(before.audit):]
    consumed_before = {d.id for d in before.decisions.values() if d.status == "consumed"}
    consumed_now = {d.id for d in after.decisions.values() if d.status == "consumed"} - consumed_before
    ids = [e.get("effect_id") for e in new_effects]
    for e in new_effects:
        eid = e.get("effect_id")
        if eid is None or eid not in consumed_now:
            out.append(("ledger_release", str(e.get("request_id"))))
            continue
        if ids.count(eid) != 1:
            out.append(("decision_used_for_multiple_effects", str(eid)))
            continue
        if sum(1 for a in new_audit if a.get("effect_id") == eid) != 1:
            out.append(("ledger_release_without_audit", str(e.get("request_id"))))
    for did in consumed_now:
        if did not in ids:
            out.append(("decision_consumed_without_effect", did))
    return out
