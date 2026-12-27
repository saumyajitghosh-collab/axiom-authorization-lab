# AXIOM successor workspace v0.5 — AX-MDL-0001 built

Date: 2026-12-27. This workspace is the v0.4 release plus the Phase 1 handoff
plus the first formal model. Every v0.4 and Phase 1 file is byte-identical to
what was shipped; the 29 hashed v0.4 files still match `RELEASE_MANIFEST.json`.

## What was built

| Path | What it is |
|---|---|
| `proofs/lean/Axiom/Policy.lean` | Lean 4 model of the D01 policy fragment, the certificate checker, and the proof of **P-SOUND** |
| `proofs/lean/README.md` | what is modelled, what is proved, what is not, how to reproduce |
| `experiments/prototype/axiom_monitor.py` | synthetic reference-monitor prototype (review, sign, decision record, commit, T15 bypass, recovery route) |
| `experiments/prototype/run_tests.py` | 21 checks: P7, T15, M-P0-01, M-P0-02, P1, P2, P3, P4, P8 |
| `specifications/MODEL_REVISION_AX-MDL-0001.json` | AX-MDL-0001 manifest: five input hashes, manifest hash, observed toolchain |
| `experiments/evidence/AX-MDL-0001/` | `lean_check.txt`, `prototype_run.txt`, `MANIFEST.json`, `baseline_integrity.txt` |
| `decisions/ADR-0002-allocate-AX-MDL-0001.md` | why a successor, what is in scope, gate status |

## Result in one line

`check_sound` is machine-checked in Lean 4.37.1 (axioms: propext, Classical.choice,
Quot.sound; no sorry, no native_decide) and the prototype passes 21/21 checks,
including the two P0 falsification controls.

## What is claimed, and what is not

- **Claimed**: P-SOUND for the D01 fragment (C12), as a theorem about the model
  AX-MDL-0001 — subject to independent review before the register is updated.
- **Tested only**: the prototype (P7 positive path, T15, M-P0-01, M-P0-02, P1,
  P2, P3, P4, P8). Not refined to the model; no cryptographic claims.
- **Not done**: forbid-closure completeness (P-COMP), the P0–P8 state-machine
  theorems, TLA+ concurrency and recovery, P5, the TCB line count.

## Gate status

G0 and G1 remain unsigned. No reviewer is named. The claim register was not
edited (it is hash-bound in AX-MDL-0000); the proposed status change for C12 is
`proposed → machine-checked-model`, pending independent review.

## Next steps

1. Independent reviewer checks that `Policy.lean` matches `POLICY_LOGIC.md`.
2. Extend the Lean model to the state machine (P0, P1, P2a, P8) in AX-MDL-0002.
3. Run TLC on a TLA+ model for P3, P4, T12 (a Java runtime is needed).
4. Count the prototype against the 800 / 2,500 line budget.
