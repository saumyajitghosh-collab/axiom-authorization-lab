# v0.8 review — three test gaps, disposition (AX-MDL-0005)

Date: 2026-12-27. Reproduced 3/3 on the frozen v0.8 prototype:
`experiments/evidence/AX-MDL-0005/gap_reproduction_v09.txt`.
Fixed in v0.9; `experiments/evidence/AX-MDL-0005/prototype_run.txt` (57/57).

| Gap (v0.8) | Reproduced | Change in AX-MDL-0005 | Control |
|---|---|---|---|
| P0 checker misses a changed ledger amount | yes — `p0_violations` returned `[]` | the ledger is append-only: `after.ledger[:len(before)]` must equal `before.ledger`; and a new effect's `amount_minor` and `beneficiary` must equal its audit record (the audit event now carries both fields) | `test_p0_changed_amount_and_deleted_entry`; negative control `p0_violations_v08` misses it |
| P0 checker misses a deleted ledger entry | yes — `[]` | same append-only check | same test; negative control as above |
| Invalid request id raises `ValueError` | yes — `int('abc')` in `_check` | `_check` returns `False` when `request_id` is not numeric; `validate` returns `None`, `commit` returns `False` | `test_invalid_request_id_denied`; positive control: a numeric id still validates |

## Formal model changes (AX-MDL-0005, `StateMachine.lean`)

- the `commit` transition now requires `Accepts` (the certificate checker
  accepts the permit goal) instead of assuming `Valid`; `P1` is derived from
  `check_sound` (P-SOUND);
- explicit transitions: `enrol`, `deactivate`, `review`, `confirm`, `sign`,
  `validate`, `commit`, `revoke`, `recover`, `bypass`;
- `P2a` and `P8` proved over the approvals and review records;
- `P7` — a concrete reachable lawful release (states `s1`–`s10`).
