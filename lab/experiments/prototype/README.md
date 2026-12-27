# Prototype reference monitor — AX-MDL-0001

Synthetic only. No network, no real funds, no real credentials. This is a
tested prototype, not a refined implementation.

- `axiom_monitor.py` — the monitor: D01 fragment (facts, rules, `derive` oracle,
  `check_cert` certificate checker), canonical envelope and digests, the review
  / confirm-and-sign step (P8), the decision record, `commit`, the T15 bypass
  attempt, and a second route (`recovery_release`) for the M-P0-02 mutant.
  `effects()` enumerates protected effects from state deltas, not from
  transition names.
- `run_tests.py` — 21 checks covering the P7 positive path, T15, M-P0-01,
  M-P0-02, P1 invalid certificate, P2 separation of duties, P3 replay, P4 stale
  policy and P8 view binding.

## Run

    cd experiments/prototype && python3 run_tests.py

Exit code 0 and `21/21 checks passed`; the recorded output is
`experiments/evidence/AX-MDL-0001/prototype_run.txt`.

## What the controls mean

| Control | What it shows |
|---|---|
| P7 | two distinct enrolled subjects, valid certificate, one commit, one audit event |
| T15 | a direct adapter call with no decision is denied and leaves no effect |
| M-P0-01 | with only the T15 guard removed, the effect occurs with no decision — P0 is violated |
| M-P0-02 | the same effect reached through a differently named route is still found by `effects()` |
| P1 | a certificate that claims a checker who did not sign is rejected |
| P2 | one subject signing twice yields no permit (no `distinct` fact) |
| P3 | a second validation of the same request finds no unused id |
| P4 | a policy version bump after approval blocks the commit |
| P8 | an envelope changed after review cannot be confirmed |
| P5 | a placeholder check that tenant-A facts carry no tenant-B record |

## Limits

The tests are not a proof and the prototype is not refined to the Lean model.
The P5 check is a placeholder. The forbid rule exists but no `blocked_recipient`
fact is exercised. Crypto is not modelled: digests and "signatures" are hashes.
