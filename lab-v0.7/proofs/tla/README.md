# TLA+ model — AX-MDL-0003 (P3, P4)

`AxiomRelease.tla` is a bounded TLA+ model of the release state machine for
two concurrency/freshness properties.

## Run

With TLA+ tools 1.8.0 (`tla2tools.jar`, sha256
`660e7b331afbf57249801377f8352d12d953c838bf94e1dedd6b4c42bc6766c8`) and a
Java 17 runtime:

    java -cp tla2tools.jar tlc2.TLC -config guarded.cfg AxiomRelease.tla

| Config | Guards | Expected |
|---|---|---|
| `guarded.cfg` | CheckUnused = TRUE, CheckAtCommit = TRUE | no error (P3, P4, P0a hold) |
| `reuse_request.cfg` | CheckUnused = FALSE | **P3 violated** (a request released twice) |
| `stale_decision.cfg` | CheckAtCommit = FALSE | **P4 violated** (a stale decision commits after a policy change) |

Recorded outputs: `experiments/evidence/AX-MDL-0003/tlc_*.txt`.

## What the model says

- `Validate(r)` issues a decision `<<r, pv, serial>>` at the current policy
  version; `Commit(r, p, k)` consumes one decision and appends to the ledger;
  `Revoke` bumps `pv`; `Skip` is a denied attempt (no state change).
- `P3`: no two positions of the ledger hold the same request id.
- `P4`: the policy version recorded in the decision used for a release equals
  the policy version in force at that commit.
- `P0a`: every release used an issued decision.

## Limits

Bounded: `Requests = {1,2}`, `MaxPV = 2`, `MaxDec = 2`. TLC explores a finite
state space (guarded run: 348 states generated, 171 distinct). A pass says
nothing beyond these bounds and nothing about the implementation. The model
does not include the certificate checker (Lean, AX-MDL-0001) or the code
(prototype, AX-MDL-0002).
