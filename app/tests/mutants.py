"""Test-only mutants for the AXIOM app (AX-MDL-0004).  NOT part of the monitor."""

from __future__ import annotations

from axiom_app.monitor import Monitor, digest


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
