# Claim register — v0.7 addendum (AX-MDL-0003)

Additive to the frozen `research/CLAIM_REGISTER.md` (v0.5). The frozen file is
unchanged; this file records the status changes and the new prior-art baseline
proposed after the AX-MDL-0003 run. All statuses are **pending independent
review** — nothing here is a sign-off.

Status vocabulary (unchanged): proposed | literature-established-with-assumptions |
bounded-model-checked | machine-checked-model | implementation-tested |
implementation-refined | independently-reviewed | disproved.

## New and updated rows

| ID | Claim under study | Assumptions / dependencies | Proposed status | Required evidence / limitation |
|---|---|---|---|---|
| C03 | P0 complete mediation | A04–A08; deployment A03 | **machine-checked-model** (model AX-MDL-0003; pending review) | `proofs/lean/Axiom/StateMachine.lean`: `P0_complete_mediation`; effect relation `Effect` is the ledger delta, not a transition name; the model has no state-change path except `commit` |
| C04 | P1 only a permitted release commits | A01, A04–A09; P0, P-SOUND | **machine-checked-model** (AX-MDL-0003; pending review) | `P1_authorization_soundness`: any commit that changes the ledger has `Valid s env`; `Valid` = Permit derivable and Forbid not derivable from trusted facts |
| C06 | P3 at most one release per request | A04, A05, A07; P0 | **bounded-model-checked** (TLC, bounds in the cfg; pending review) | `proofs/tla/AxiomRelease.tla`, config `guarded.cfg`: 348 states generated, 171 distinct, no error; `reuse_request.cfg` (guard removed) violates P3 |
| C07 | P4 no stale decision at commit | A01, A02, A04, A05, A07, A08; P0, P1 | **bounded-model-checked** (TLC; pending review) | same spec, `stale_decision.cfg` (re-check at commit removed) violates P4 |
| C13 | Gate Symphony prior-art baseline: a deterministic gate network with a no-autonomous-path theorem already establishes that an agent cannot execute a protected action without gate satisfaction | Ghosh 2026, SSRN 7255542 (DOI 10.2139/ssrn.7255542) | **literature-established-with-assumptions** | Boolean-algebra proof in the paper; no machine-checked model, no review-to-sign binding (P8), no observation boundary (O1–O8); AXIOM must not claim this idea as new |
| C14 | The v0.6 prototype closes review counterexamples CR01–CR06 | none (tested only) | **implementation-tested** (pending review) | `lab-v0.6/experiments/evidence/AX-MDL-0002/` — 6/6 reproduced on v0.5, 37/37 on v0.6 |

## How C13 changes the claim register

Gate Symphony is now the prior-art baseline for the "AI proposes, boundary
disposes" idea (see `research/PRIOR_ART_ADDENDUM_v0.6.md`). The remaining
AXIOM claims that are not prior art in that paper:

- a **machine-checked** policy model (`check_sound`, AX-MDL-0001) and a
  machine-checked state machine for P0/P1 (AX-MDL-0003);
- the **assumption register** A01–A12 and this claim register with evidence
  tiers;
- the **review-to-sign binding** P8 and the **observation boundary** O1–O8;
- recorded **negative results** (CR01–CR06) as first-class evidence.

These are a composition hypothesis, not an established novelty claim.

## What has not changed

- C01, C02, C05 (P2a), C08 (P5), C09 (P6), C10 (P7), C11 (P8), C12 (P-SOUND)
  keep their earlier status: C12 is machine-checked-model (AX-MDL-0001);
  the rest remain proposed.
- No gate is signed; G0 and G1 are still pending.
