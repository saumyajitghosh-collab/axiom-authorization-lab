# Lean model — AX-MDL-0001

`Axiom/Policy.lean` formalises the D01 policy fragment of
`specifications/POLICY_LOGIC.md` and proves the checker soundness obligation
P-SOUND (claim C12).

## What is modelled

- Ground atoms are `(predicate : String, args : List Nat)`; terms are constants
  or variables (`Var = Nat`); rules are function-free head/body pairs; a
  snapshot is a finite list of facts and a list of rules.
- `Derives S a` is the least fixed point of the snapshot: an inductive
  relation with a fact constructor and a rule constructor (any substitution).
- A certificate is a list of `Entry` in topological order: each entry is either
  a snapshot fact or a rule index plus a substitution whose body atoms are
  already in the accumulator. `check` folds the checker over the list, starting
  from the snapshot facts.
- `checkPermit S c goal` is the decision function: accept if `check` succeeds
  and the goal is in the accepted atom set.

## What is proved

- `checkEntry_sound` — one accepted entry only adds derivable atoms.
- `checkFrom_sound` — an accepted accumulator contains only derivable atoms.
- `check_sound` — **P-SOUND**: `check S c = some acc'` implies every atom in
  `acc'` is derivable from `S`.
- `checkPermit_sound` — an accepted goal is derivable.
- Two `example`s by `decide`: a lawful certificate is accepted; a certificate
  whose rule claim is not the instantiated head is rejected; an out-of-range
  rule index is rejected.

## Axioms

`#print axioms check_sound` reports `[propext, Classical.choice, Quot.sound]`
— the three standard Lean axioms. No `sorry`, no `native_decide`, no new axiom.

## What is not modelled

- The independent forbid/deny evaluation (it is computed from the closure, not
  from a certificate); the completeness direction P-COMP is not proved.
- The state machine, the effect relation E, P0–P8, the observation set.
- Typing of atoms, the bounded certificate decoder and the size caps of
  POLICY_LOGIC.md; the model is unbounded.
- Any cryptographic assumption.

## Reproduce

From the repository root, with Lean 4.37.1:

    lean proofs/lean/Axiom/Policy.lean

Expected output: the two `#check` / `#print axioms` lines recorded in
`experiments/evidence/AX-MDL-0001/lean_check.txt`, exit code 0.

## v0.7 — StateMachine.lean (AX-MDL-0003)

`Axiom/StateMachine.lean` imports this module and models the release state
machine (propose, approve, validate, commit, bypass, revoke). Machine-checked
there: `P0_complete_mediation`, `P1_authorization_soundness`,
`no_effect_without_commit`, `blocked_recipient_not_valid`.

    lean -o Axiom/Policy.olean Axiom/Policy.lean
    LEAN_PATH=. lean Axiom/StateMachine.lean

## v0.9 — StateMachine.lean (AX-MDL-0005)

The state machine is rebuilt with explicit transitions (enrol, deactivate,
review, confirm, sign, validate, commit, revoke, recover, bypass). `commit`
requires `Accepts` (the certificate checker accepts the permit goal) and
`P1_authorization_soundness` follows from `check_sound` (P-SOUND). Also
machine-checked: `P0_complete_mediation`, `P2a_separation_of_duties`,
`P8_review_binding`, `P7_lawful_release`, `no_effect_without_commit`.

    lean -o Axiom/Policy.olean Axiom/Policy.lean
    LEAN_PATH=. lean Axiom/StateMachine.lean
