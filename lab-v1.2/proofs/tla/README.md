# TLA+ models

Two bounded TLA+ models. Both use `tla2tools.jar` (sha256
`660e7b331afbf57249801377f8352d12d953c838bf94e1dedd6b4c42bc6766c8`) and a
Java 17 runtime. The tool recorded in the evidence manifests is
TLC2 Version 2026.12.27.014309 (rev: 52a6ba2).

    java -XX:+UseParallelGC -Xmx1g -cp tla2tools.jar tlc2.TLC -config <cfg> <model>.tla

## AxiomRecovery.tla — AX-MDL-0008 (v1.2): durable recovery, concurrent retry

Baseline: the v1.1 Lean model (AX-MDL-0007). The commit is either atomic
(`AtomicCommit = TRUE`: check, ledger append and consumed mark in one step) or
split (`BeginCommit`, `WriteLedger`, `MarkConsumed`). `Crash` loses the
volatile state (`pending`, `written`); the durable state (ledger, consumed,
used, issued, pv) survives. `Recover` restarts the monitor: `RecoveryScans`
rebuilds `consumed` from the ledger, `RecoveryForgets` drops it.
`CheckPending` refuses to begin a commit while one is in flight for the same
request.

| Config | Guards removed | Expected |
|---|---|---|
| `guarded_recovery.cfg` | none | no error (P3, P4, P0a hold); 861 states, 342 distinct |
| `crash_between_writes.cfg` | AtomicCommit, RecoveryScans | **P3 violated**: WriteLedger → Crash → Recover → WriteLedger |
| `concurrent_retry.cfg` | AtomicCommit, CheckPending | **P3 violated**: two BeginCommit pass the check |
| `replay_after_recovery.cfg` | RecoveryScans, RecoveryForgets | **P3 violated**: replay re-releases |

Recorded outputs: `experiments/evidence/AX-MDL-0008/tlc_*.txt`.

## AxiomRelease.tla — AX-MDL-0003 (v0.7): P3 and P4, no crash

| Config | Guards | Expected |
|---|---|---|
| `guarded_release.cfg` | CheckUnused = TRUE, CheckAtCommit = TRUE | no error (P3, P4, P0a hold); 348 states, 171 distinct |
| `reuse_request.cfg` | CheckUnused = FALSE | **P3 violated** (a request released twice) |
| `stale_decision.cfg` | CheckAtCommit = FALSE | **P4 violated** (a stale decision commits after a policy change) |

## Limits

Bounded: `Requests = {1, 2}`, `MaxPV = 2`, `MaxDec = 2`. A pass says nothing
beyond these bounds and nothing about the implementation. The Lean model
(AX-MDL-0007) does not yet include crash or recovery.
