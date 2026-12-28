# Refinement map — Python monitor (v0.9) to Lean model (AX-MDL-0005)

Not a refinement proof. This table records which Python transition corresponds
to which Lean constructor, so that a later refinement claim has a place to
start. The Lean model is the specification side; the Python prototype is the
implementation side.

## Transitions

| Python (`experiments/prototype/axiom_monitor.py`) | Lean (`proofs/lean/Axiom/StateMachine.lean`) | Notes |
|---|---|---|
| `Monitor.review(subject, env)` | `Step.review` | Python returns a challenge token; Lean stores a `Review` record |
| `Monitor.confirm_and_sign(subject, challenge, env)` — check record and mark confirmed | `Step.confirm` | Python does confirm and sign in one call; Lean splits them |
| `Monitor.confirm_and_sign(...)` — add approval, mark challenge used | `Step.sign` | requires an active enrolment with the same subject |
| `Monitor.validate(env, cert)` | `Step.validate` | both require the certificate checker to accept the permit goal |
| `Monitor.commit(env, cert, decision_id)` | `Step.commit` | both re-check at the linearisation point and consume the decision |
| `Monitor.deactivate(subject)` | `Step.deactivate` | `active` fact comes from the enrolment record |
| enrolment record (constructor argument) | `Step.enrol` | Lean has an explicit enrolment transition |
| policy version bump (`state.policy_version`) | `Step.revoke` | Lean: `policyVersion + 1` |
| recovery (no state change) | `Step.recover` | stuttering step |
| `Monitor.bypass_attempt(env)` | `Step.bypass` | always denied in the guarded model |
| `Monitor.facts(env)` | `facts` | same atoms: release, maker, checker, active, distinct, current_policy, current_state, unused, fresh, over_limit, blocked_recipient |
| `policy.check_cert(...)` | `check` (Policy.lean) | P-SOUND links `check` to `Derives` |
| `p0_violations(before, after)` | — | a test-level checker; not a Lean transition |
| mutants (`mutants.py`) | — | test-only; not part of the model |

## Known differences (not yet refined)

- **Typing.** Python request ids are strings checked with `isdigit`; Lean uses
  `Nat`. A non-numeric id is denied in Python and cannot be expressed in Lean.
- **Amount.** Python amounts are integers and may be negative; Lean `amount`
  is `Nat`, so `wellformed` checks `amount > 0`.
- **Review challenge.** Python derives the challenge with SHA-256 over
  (subject, digests, clock, count); Lean takes the challenge as a `Nat` chosen
  by the transition. The unguessability of a challenge is a cryptographic
  assumption (A01), not modelled in Lean.
- **Decision ids.** Python hashes; Lean uses `Nat`.
- **Enrolment.** Python starts from a fixed `ENROLLED` dict and offers
  `deactivate`; Lean has both `enrol` and `deactivate` transitions and starts
  from `InitState` (empty enrolment).
- **`confirm_and_sign`.** One Python call implements two Lean transitions.
- **`stateVersion`.** Python bumps it on commit; Lean does the same in
  `Step.commit`.
- **`clock`.** Never advanced in either implementation.

## How the controls are run

`experiments/prototype/run_tests.py` runs the 57 checks (original controls,
CR01–CR10 regressions, the three v0.8 test gaps, and the mutants). The mutants
in `mutants.py` remove one guard each and must fail the corresponding check.
