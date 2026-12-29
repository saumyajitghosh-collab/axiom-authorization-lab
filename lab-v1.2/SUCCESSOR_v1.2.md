# AXIOM successor v1.2 — AX-MDL-0008

Date: 2026-12-29. Successor to `lab-v1.1/`; earlier workspaces unchanged.

- `proofs/tla/AxiomRecovery.tla` — bounded model of durable recovery and
  concurrent retry safety (crash between durable writes, recovery, retry),
  with `guarded_recovery.cfg` and three mutant configs.
- `proofs/tla/AxiomRelease.tla` — the v0.7 model, kept, configs renamed to
  `guarded_release.cfg`.
- `specifications/MODEL_REVISION_AX-MDL-0008.json`,
  `experiments/evidence/AX-MDL-0008/`, `decisions/ADR-0009-AX-MDL-0008.md`.
- The Lean model is the v1.1 model (AX-MDL-0007), unchanged.
