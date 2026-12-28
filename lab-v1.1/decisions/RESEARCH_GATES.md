# Phase gates, definition of done and sign-off (v0.3)
All gates pending. Owners below are role assignments, not actual approval, and no independent reviewer has yet been named. Saumyajit is proposed research sponsor and retains go/no-go authority; designate named individuals for role ownership and reviewers before approval. Codex may prepare/check evidence but is not automatically an independent human reviewer. Record pass only for exact scope/revision and evidence. A required field or material unknown => pending/failed; partial checks remain individually labelled. Sponsor cannot convert failed proof into pass.
| Gate | Responsible owner role | Reviewer/sign-off role | Current sign-off |
|---|---|---|---|
| G0 scoped problem/novelty | Research lead (name TBD) | Research sponsor + domain/security reviewer (name TBD) | PENDING |
| G1 specification/model | Formal model author (name TBD) | Independent spec reviewer (name TBD) + sponsor | PENDING |
| G2 proof/model evidence | Formal verification lead (name TBD) | Independent proof reviewer/reproducer (name TBD) + sponsor | PENDING |
| G3 implementation/refinement | Reference monitor implementation lead (name TBD) | Independent security/implementation reviewer (name TBD) + sponsor | PENDING |
| G4 consolidated review | Research lead (name TBD) | Independent specialist reviewer (name TBD) + sponsor | PENDING |

## G0 — Definition of done
- Phase 1 literature search methodology, dated bibliography, prior-art matrix, threat/asset/attacker/assumption scope and a defensible research question are complete within PHASE1_DELIVERABLES.md caps.
- Compare CaMeL, PCA, seL4, policy logic and prior-art composition; explicit novelty hypothesis or negative novelty finding, benchmarks and exclusions. No unsupported novelty claim.
- Record open assumptions/constraints, initial sink and observation inventories, research tools/paths and realistic resources. Sponsor and domain/security reviewer approve exact version and scope, or record objections. No implementation authorization implied.

## G1 — Definition of done
- G0 signed; allocated model revision with exact file hashes, executable formal spec/semantics and dependency/tool pin or relevant assessed toolchain (no model-check claim yet). Freeze P0–P8/P-SOUND and A IDs for this revision; no informal redefining Valid or closed-loop definition of safety.
- State, initial condition, full transition and independently defined effect/observation relations explicit, including T15 direct bypass, admin/failure/recovery, proof-check/deny semantics and P8 envelope/view relation.
- Complete modeled sink inventory and coverage matrix; justified exclusions vs unresolved actual deployment paths; proof obligations/formal definitions and model scope. P0 mutant removal of guard and P7 lawful path specified (not claimed executed).
- Verify nonvacuity scenarios are reachable candidates, list negative controls, model-check bounds and plan for inductive/relational proofs. All relevant assumptions explicitly linked; reviewer signs specification or lists unresolved blockers before claimed checks. No assumption treated as proof.

## G2 — Definition of done
Use experiments/EVIDENCE_PROTOCOL.md and PROOF_HEADER_TEMPLATE.md. For each claimed property: pinned model revision, hash, precise proposition, assumptions/dependencies, exact commands/tool pins, raw evidence, independent rerun, appropriate evidence tier. Include mutation M-P0-01 and M-P0-02 baseline/negative results, P7 positive, UNSAT/SAT/counterexample/unknown handling, bound and proof-hole/axiom audit. Pending/failed obligations remain so; no blanket pass without reviewed target scope. Independent proof reviewer and sponsor sign exact claims. G2 cannot establish deployment complete mediation or human independence.

## G3 — Definition of done
- G2 signed for intended claims. Small synthetic reference implementation uses reviewed standard libraries; TCB and external dependency inventory, LOC size reports, pinned versions and budget disposition recorded.
- Every actual protected sink and entry/adapter (API/DB/OS/admin/recovery/agent/log/output paths) maps to a modeled effect, verified authorization path and conformance/refinement artifact. Identify all unknown routes, bypass risks and explicit exclusions; no full P0-deployment pass if critical paths unknown.
- Repeat reproducible P7 valid case, P0 bypass/mutation controls, P2/P8 mismatches, P3 concurrency/retry, P4 revocation and P5 observer comparisons in synthetic lab; expected/actual results and residual risks. Correctness measurements alone do not replace refinement.
- For full implementation-verified claim: reviewed refinement/correspondence proof covering relevant paths, trusted assumptions evidence, independent review, no unresolved material violations. If only differential/property testing is available, label **implementation-tested prototype**, not implementation-refined; full G3 proof claim remains incomplete. No real transactions or production certification.
- Implementation lead and independent security reviewer sign the exact scope, commit, dependency hashes, test/proof evidence and limitations; sponsor reviews continuation.

## G4 — Definition of done
All required scoped gates and unresolved limitations disclosed; independent specialist reproduces claimed checks, reviews cryptographic/identity/TCB assumptions, novelty comparison and benchmarks. White paper draft supported by evidence register; publication decision separate, no unauthorized publishing.

## Sign-off record template (one copy per gate and scope)
Gate ID and exact target scope:
Model revision/manifest hash and Git commit if applicable:
Owner name/role:
Reviewer name/role and independence:
Research sponsor:
Required evidence artifacts and hashes:
Checklist item results (pass/fail/pending/not applicable + justification):
Unresolved blockers, exclusions and conditional claims:
Decision: PENDING / PASS_FOR_STATED_SCOPE / FAIL
Owner sign-off and UTC date:
Reviewer sign-off and UTC date:
Sponsor decision/sign-off and UTC date:
Recheck triggers (new model revision, assumptions, scope, dependency or failed test):
No blank sign-off implies approval; don't fabricate dates or names.

## v0.4 gate evidence anchor
Sign-off records must include model revision (spec-only at G0, allocated as required for later proofs), governance revision ID/digest, release ID/digest or separately approved successor equivalent, and verified baseline integrity. For Phase 1, proof of no in-place baseline changes via externally anchored pre/post checks is part of G0 readiness. Proposed deltas stay in research/SPEC_REVIEW.md; gate authors never edit immutable records. A mismatch or unapproved successor is a blocker. Keep historical evidence bound to its original governance.
