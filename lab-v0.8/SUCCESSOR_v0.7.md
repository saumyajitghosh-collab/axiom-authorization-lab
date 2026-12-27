# AXIOM successor v0.7 — AX-MDL-0003: P0/P1 in Lean, P3/P4 in TLC, Gate Symphony in the claim register

Date: 2026-12-27. Successor to `lab-v0.6/`. Everything in `lab/` and `lab-v0.6/`
stays as published.

## New

- `proofs/lean/Axiom/StateMachine.lean` — P0 complete mediation, P1
  authorization soundness, no effect without a commit, blocked recipient is
  never valid. Machine-checked in Lean 4.37.1, no `sorry`.
- `proofs/tla/AxiomRelease.tla` + `guarded.cfg`, `reuse_request.cfg`,
  `stale_decision.cfg` — bounded TLC model for P3 and P4; guarded config
  passes (348 states), the two guard-removed configs violate P3 and P4.
- `research/CLAIM_REGISTER_v0.7.md` — C03/C04 machine-checked-model, C06/C07
  bounded-model-checked, C13 Gate Symphony prior-art baseline, C14 CR fixes.
- `specifications/MODEL_REVISION_AX-MDL-0003.json`,
  `experiments/evidence/AX-MDL-0003/`.
- `decisions/ADR-0004-AX-MDL-0003.md`.

## Reproduce

    cd proofs/lean
    lean -o Axiom/Policy.olean Axiom/Policy.lean
    LEAN_PATH=. lean Axiom/StateMachine.lean

    cd proofs/tla
    java -cp tla2tools.jar tlc2.TLC -config guarded.cfg AxiomRelease.tla

## Still open

P2a, P5, P6, P7 (no non-vacuity witness yet), P8; refinement of the Python
monitor; no gate signed.
