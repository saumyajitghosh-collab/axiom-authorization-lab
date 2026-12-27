# AXIOM successor v0.6 — AX-MDL-0002: counterexamples closed

Date: 2026-12-27. Successor to `lab/` (v0.5). Everything in `lab/` stays as
published; this folder is a copy with the changes below.

## What changed

- `experiments/prototype/axiom_monitor.py` — hardened monitor (AX-MDL-0002):
  closes review counterexamples CR01–CR06, adds `over_limit` and
  `blocked_recipient` forbid facts from trusted configuration.
- `experiments/prototype/policy.py` — the D01 fragment module.
- `experiments/prototype/run_tests.py` — 37 checks (was 21): original controls
  + one regression per counterexample + the policy-block test.
- `specifications/MODEL_REVISION_AX-MDL-0002.json` — manifest (5 inputs).
- `experiments/evidence/AX-MDL-0002/` — `cr_reproduction.txt` (6/6 reproduced
  on the frozen v0.5 code), `prototype_run.txt` (37/37), `MANIFEST.json`.
- `research/COUNTEREXAMPLES_v0.6.md` — CR01–CR06 disposition table.
- `research/PRIOR_ART_ADDENDUM_v0.6.md` — Gate Symphony (SSRN 7255542) added.
- `decisions/ADR-0003-AX-MDL-0002.md`.

## Unchanged

- `proofs/lean/Axiom/Policy.lean` and the Lean proof (AX-MDL-0001).
- `lab/` itself (v0.5) and its evidence.
- No claim status changed; no gate signed.

## Run

    cd experiments/prototype && python3 run_tests.py
