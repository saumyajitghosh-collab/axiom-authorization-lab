# ADR-0002 — allocate AX-MDL-0001 and build the first model (successor workspace)

Date: 2026-12-27. Status: proposed; sponsor instruction recorded, independent review pending.

## Decision

On the sponsor's instruction ("You build it here", 2026-12-27) the first formal
model was built in a **successor workspace**, `AXIOM-research-lab-v0.5/`, which
contains the v0.4 release and the Phase 1 handoff unchanged. No v0.4 or Phase 1
file was edited; the 29 hashed v0.4 files still match `RELEASE_MANIFEST.json`
(recorded in `experiments/evidence/AX-MDL-0001/baseline_integrity.txt`).

New artefacts:

- `proofs/lean/Axiom/Policy.lean` — Lean 4 model of the D01 fragment and a
  machine-checked proof of **P-SOUND** (C12).
- `experiments/prototype/` — a Python reference-monitor prototype and 21
  synthetic checks (P7, T15, M-P0-01, M-P0-02, P1, P2, P3, P4, P8).
- `specifications/MODEL_REVISION_AX-MDL-0001.json` — the AX-MDL-0001 manifest
  (five input hashes, manifest hash, toolchain observation).
- `experiments/evidence/AX-MDL-0001/` — run outputs, manifest, integrity record.

## Why a successor and not an edit

BASELINE_POLICY.md: after Phase 1, an approved action creates a separate
successor snapshot preserving the original baseline and its manifest. The v0.4
verifier (`verify_release.py --allow-phase1`) allows only the six Phase 1
research files and `research/proposals|evidence|appendices/`; model files in
`proofs/` and `specifications/` are therefore a successor, not an addition.
AX-MDL-0000, AX-GOV-0001 and AX-REL-0004 are untouched.

## Scope of AX-MDL-0001

Covered: the D01 policy fragment (facts, rules, least fixed point), the
certificate checker, P-SOUND. Prototype-level tests for a subset of T01–T20.
Not covered: the forbid closure, P-COMP, the state machine and P0–P8 as
theorems, the observation set, TLA+ concurrency, cryptographic assumptions,
refinement of the prototype to the Lean model.

## Gate status

G0 and G1 are still **unsigned**: no reviewer has been named and no sign-off
record has been filled in. This ADR records a sponsor instruction to build, not
a gate pass. A reviewer must check that the Lean statement matches
POLICY_LOGIC.md before C12 changes status from `proposed`.
