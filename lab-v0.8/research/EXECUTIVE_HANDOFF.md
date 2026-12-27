# Executive handoff — Phase 1

Date: 2026-12-27. Six additive documents; no shipped file was edited. Nothing here is a gate approval.

## Strongest plausible scoped claim

Under assumptions A01–A12, and in a model of the monitor, a release commits only if two distinct enrolled subjects each reviewed the canonical envelope, signed it, and a small checker verified a derivation from the current policy snapshot, with one decision record consumed atomically. That is a theorem about a model (AX-MDL-0001, once proved), not a property of any running system. It is not a claim of unbreakability: timing, host compromise, human comprehension and availability stay outside.

## Findings

- **Literature.** Every property in the frozen catalogue has a prior parent (Shannon; proof-carrying authorization; reference monitors and seL4; noninterference; Cedar/SecPAL; WYSIWYS). No single system found combines a checked authorisation invariant, an atomic effect, a trusted review-to-sign binding, a declared observation boundary and an AI adversary.
- **Spec.** Ten proposed deltas (SR-01–SR-10), all pending, none applied. Cross-references in the frozen catalogue are consistent.
- **Tools.** Lean 4 for the logical kernel, TLA+/TLC for concurrency and recovery, a small Python monitor for differential tests. Versions observed, not pinned.

## Most important open risks

1. The 800-line verifier budget may be infeasible (SR-08).
2. Termination sensitivity and timing channels remain open (P5, O8).
3. No refinement: the implementation will be "tested", not "refined".
4. Two distinct humans is an organisational fact (A02), not a theorem.
5. Twelve weeks for P-SOUND and P0 is optimistic.

## Decisions requested

Accept or reject SR-01–SR-10; name an independent reviewer; approve allocation of AX-MDL-0001.

## Gate readiness

G0: documents complete, awaiting sponsor and reviewer sign-off. G1: not started. No gate passed. Sign-off fields in RESEARCH_GATES.md are blank.

## Word counts (whitespace tokens, tables and headings included)

LITERATURE_REVIEW.md 3,148; PRIOR_ART_MATRIX.md 1,160; SPEC_REVIEW.md 1,343; FORMAL_METHODS_DECISION.md 1,052; PHASE2_PLAN.md 1,033; EXECUTIVE_HANDOFF.md 367; total 8,103 against the 11,000 cap.

## Release integrity

Pre-flight, 2026-12-27, `python3 verify_release.py --expected-manifest 5f5b61def7d161a7567b16b116e059ea3f5275890ff472fd96a4e50c189347ca`:

- AX-MDL-0000: 9 inputs OK, SHA256 a0548ff1a0f566d020c4c153fdddf9fc25d47e7c3ec9e506e20fa67060551b47
- AX-GOV-0001: 11 inputs OK, SHA256 382fbdbc3c4ec4d6c4d93c889242c9f4b4959d048730d8cbaf979010cb5af885
- AX-REL-0004: 29 hashed files + manifest = 30 shipped files OK
- RELEASE MAP SHA256 5f5b61def7d161a7567b16b116e059ea3f5275890ff472fd96a4e50c189347ca

Post-flight with `--allow-phase1`: same three digests, six added files permitted, no shipped file changed.
