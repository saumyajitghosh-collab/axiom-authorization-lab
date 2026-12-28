# AXIOM successor v0.8 — AX-MDL-0004: CR07–CR10 closed

Date: 2026-12-27. Successor to `lab-v0.7/`. `lab/`, `lab-v0.6/` and `lab-v0.7/`
are unchanged.

- `experiments/prototype/axiom_monitor.py` — hardened monitor (v0.8)
- `experiments/prototype/mutants.py` — test-only negative controls
- `experiments/prototype/run_tests.py` — 51 checks
- `experiments/evidence/AX-MDL-0004/` — reproduction of CR07–CR10 on v0.7 (4/4)
  and the v0.8 run (51/51)
- `specifications/MODEL_REVISION_AX-MDL-0004.json`
- `research/COUNTEREXAMPLES_v0.8.md`
- `decisions/ADR-0005-AX-MDL-0004.md`

Run: `cd experiments/prototype && python3 run_tests.py`
