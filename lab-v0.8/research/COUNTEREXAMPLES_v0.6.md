# Review counterexamples CR01–CR06 — record and disposition (AX-MDL-0002)

Source: independent synthetic-lab review of AXIOM v0.5, 2026-12-27 (six added
local checks against the v0.5 prototype). This file records each finding, the
reproduction on the frozen v0.5 code, the change made in AX-MDL-0002, and the
regression check that now fails if the fix is removed.

Reproduction: `experiments/evidence/AX-MDL-0002/cr_reproduction.txt` (6/6
reproduced against `lab/experiments/prototype/axiom_monitor.py`, unchanged).
Fix evidence: `experiments/evidence/AX-MDL-0002/prototype_run.txt` (37/37).

| ID | Finding (v0.5) | Reproduced | Change in AX-MDL-0002 | Regression check |
|---|---|---|---|---|
| CR01 | `commit` accepted a caller-built decision dict with no approver records | yes — ledger 1 with no approvals | `commit(env, cert, decision_id)` takes an id only; the record must exist in monitor state (`state.decisions`), match the envelope digest and be unused; non-string ids are refused | `test_cr01_forged_decision` |
| CR02 | two decisions validated before the first commit produced two releases | yes — ledger 2 for request 101 | a decision is consumed once (`status`); commit re-checks the unused request id and consumes decision, id, ledger row and audit event in one step | `test_cr02_two_decisions_one_release` |
| CR03 | a policy-version change between validate and commit did not stop the old decision | yes — commit after `policy_version → 2` | commit re-runs the full check at the linearisation point: current policy/state version, freshness, unused id, permit and forbid from the current snapshot | `test_cr03_policy_change_between_validate_and_commit` |
| CR04 | review metadata was caller-controlled; a forged review record with a real challenge confirmed a different envelope | yes — forged record accepted | the monitor stores the review record against the challenge and returns only the challenge; `confirm_and_sign(subject, challenge, shown)` compares against the stored record; a challenge is single-use | `test_cr04_review_metadata_not_caller_controlled` |
| CR05 | an empty certificate was accepted when the closure permitted the goal | yes — `validate(env, [])` returned a decision | `validate` requires the Permit goal in the *accepted certificate accumulator*, not only in the closure; closure and forbid are still evaluated independently | `test_cr05_empty_certificate` |
| CR06 | the P0 checker missed an unauthorised duplicate effect after a legitimate release (it matched any historical decision/audit) | yes — ledger 2, `p0_violations == []` | `p0_violations` is per-transition and one-to-one: every new ledger effect must carry the id of a decision consumed in that transition and exactly one audit event; a consumed decision with no effect is flagged too | `test_cr06_duplicate_effect_after_release` |

## Additional change requested by the review

Trusted-policy facts: `over_limit` (amount above `limit_minor`, default 50,000
minor units) and `blocked_recipient` (beneficiary in the trusted blocklist) are
now built from trusted configuration and feed two independent `forbid` rules.
An approved-but-disallowed transfer is denied by policy, not by withholding an
approval. Checks: `test_policy_blocks`.

## What the findings do and do not change

- They do **not** touch the Lean theorem `check_sound` (AX-MDL-0001, unchanged):
  it is about derivability from a snapshot, not about who may mint a decision.
- They show that a proved policy logic and a proved boundary are different
  obligations: P0, P3, P4 and P8 are state-machine properties and still have no
  proof. They remain `proposed`.
- AX-MDL-0001 and its evidence stay frozen; this record is additive.
