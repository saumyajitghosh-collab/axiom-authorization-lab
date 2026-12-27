# Initial P0 sink inventory and coverage matrix (v0.3)
All rows are planned model routes for the synthetic demonstrator. Physical/implementation entry points, refinement proof and test evidence are **TBD**, never inferred from this table. Inventory by resource/object and observable effect, not only endpoint labels. For each row, record all actual adapters, entry points, path through monitor, exact witness, effect event, model obligation/trace, implementation evidence, status/owner. Missing route = unknown, not covered.

| Sink | Protected effect independent of transition name | Candidate route(s) | Witness / guard | Planned counterexample or coverage check | Status |
|---|---|---|---|---|---|
| S01 | Synthetic ledger release/write and outward release event | T05,T15,T12 | Exact release W, atomic consume, scope/version | M-P0-01/02, unauthorized direct attempt, valid T05 | proposed |
| S02 | Protected client record read | T06,T03,T04,T10 | Read-specific W with tenant/resource scope, internal trusted read role where appropriate | Cross-tenant read attempt, inspect read events even without emission | proposed |
| S03 | Protected client record modification | T16,T12 | Write-specific W and state/version guard | Attempt to update another tenant; recovery mutation | proposed |
| S04 | Tool/agent context or external message, notification/export payload/destination | T07,T13,T14,T18 | Output-specific W and label/capability/declassification decision | Unauthorized high-to-low emission; no permitted D initially | proposed |
| S05 | UI review fields/approval view exposure | T03,T06 | Scoped read/output W, canonical exact render | Low viewer receives high fields or stale rendering | proposed |
| S06 | Confirmation/sign intent and approval store write | T03,T20 | Authenticated subject/role, trusted review/challenge/digest binding, dedicated approval authority | Changed payload, forged/stale view/approval rejected | proposed |
| S07 | Policy rules/config and version update | T08,T12 | Dedicated policy-administration W, authorized version transition | Agent attempts own permit rule; stale restore | proposed |
| S08 | Enrolment/credential/role administration, rotation or revocation | T09,T12 | Dedicated identity authority W, canonical subject mapping, active/revoked-version guard | Same subject with two keys; unprivileged role grant; stale restore | proposed |
| S09 | Consumed-ID and release uniqueness state | T05,T12 | Exact same W atomically bound to ledger release; trusted restore | Retry/crash cannot recreate unused ID | proposed |
| S10 | Audit append/event mutation or deletion | T05,T19,T12 | Enumerated derived audit effect of W or dedicated admin W; immutable history | Audit omission, erase/alter, wrong event binding | proposed |
| S11 | Audit query/log access, metrics/transcript/trace | T10,T18,T06 | Scoped read and output W, low-observation projection | Global count, error size, secret trace exposure | proposed |
| S12 | Checkpoint create/restore/recovery changes | T11,T12 | Dedicated recovery authority W, checkpoint consistency and rollback guard | Restore before consumed ID or audit checkpoint | proposed |
| S13 | Proof challenge/certificate exchange, permit/deny status | T04,T13,T07 | Scoped response W for protected facts; no protected info in generic denial | High-dependent proof/error length or omitted path | proposed |
| S14 | Explicit cross-boundary declassification event | T14 | Dedicated typed D rule for field/value, source, recipient/sink and policy | Ordinary release permit cannot authorize D; D empty cross-tenant | proposed |

Additional review row: public non-effect actions T01/T02/T17 and any pure computation must be checked for accidental protected reads, emits or state deltas. If present, assign a sink ID rather than treating an action name as an exemption.
Required G1: model author confirms or expands the complete modeled inventory at a pinned revision; unresolved unknown routes explicitly listed. Required G3: implementation inventory maps every actual APIs/DB/OS/network/admin/recovery/agent/log adapter to modeled sink(s), authority checks and concrete conformance evidence or records gaps. No complete-deployment claim with unknown critical paths.
