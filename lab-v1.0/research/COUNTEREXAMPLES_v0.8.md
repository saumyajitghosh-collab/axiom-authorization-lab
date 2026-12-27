# Review counterexamples CR07–CR10 — record and disposition (AX-MDL-0004, v0.8)

Source: v0.7 review findings, 2026-12-27 (four new findings; the v0.7 monitor
was the v0.6 code, so they applied to it). Reproduced 4/4 against the frozen
v0.7 prototype: `experiments/evidence/AX-MDL-0004/cr_reproduction_v08.txt`.
Fixed in AX-MDL-0004; `experiments/evidence/AX-MDL-0004/prototype_run.txt`
(51/51 checks, including positive and negative controls per finding).

| ID | Finding (v0.7) | Reproduced | Change in AX-MDL-0004 | Positive / negative control |
|---|---|---|---|---|
| CR07 | The recovery path is still a normal method: `Monitor.recovery_release(env)` writes the ledger with no decision | yes — ledger 1, `p0_violations` flags it | `recovery_release` removed from `Monitor`; the two intentional mutants (`UnguardedMonitor` M-P0-01, `RecoveryMutant` M-P0-02) live in `mutants.py`, test-only; the `guarded` flag is gone — the monitor has no unguarded write path | `test_cr07_no_recovery_path_on_monitor`: no such attribute; mutant still flagged |
| CR08 | Two effects with the same newly consumed decision pass the P0 checker | yes — `p0_violations` returned `[]` | `p0_violations` is one-to-one in both directions: a consumed decision must be the `effect_id` of exactly one new ledger effect | positive: a real commit passes; negative: v0.6 checker (`p0_violations_v06`) misses the bad state |
| CR09 | A checker deactivated after validation can still authorise the release | yes — commit returned True | the `active` fact comes from the enrolment record, not from the presence of an approval; new `deactivate(subject)` withdraws eligibility; commit re-checks at the linearisation point | positive: active checker commits; negative: `InactiveIgnoredMonitor` would commit |
| CR10 | An unsupported action with a negative amount can result in release | yes — `action=transfer`, `amount=-500` committed | `wellformed(env)`: only a supported action (`release`), a positive amount and a numeric request id produce a `release` fact; non-numeric request ids produce no facts | positive: normal request accepted; negative: `InputUncheckedMonitor` accepts the negative amount |

## Not changed

- `proofs/lean/Axiom/Policy.lean`, `StateMachine.lean` and the TLA+ model
  (AX-MDL-0001, AX-MDL-0003) are unchanged: these findings are about the
  Python prototype, not the Lean/TLA+ models. They also mean the Lean model
  does not yet describe the v0.8 input semantics or the `active` fact.
- `lab/`, `lab-v0.6/`, `lab-v0.7/` are unchanged.

## Consequence

The prototype is still tested, not refined: there is no proof that the v0.8
code corresponds to the Lean model. The next step is the state machine with
normal, adversarial, admin and recovery transitions and the P8/P2a proofs.
