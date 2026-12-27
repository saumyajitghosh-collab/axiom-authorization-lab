# Project AXIOM — Mathematical Security for the AI Era
Research Lab release v0.4 / AX-REL-0004. A proof-based security research workspace, not an unhackable product or completed formal proof. Design aims to make certain precisely defined security properties resistant to arbitrary AI-generated requests under explicitly stated assumptions. Preserve independent review, realistic trust boundaries, and honest evidence tiers.

## Start Phase 1
1. Extract a fresh copy, optionally create a private Git repository. Keep the delivered ZIP and independently recorded release-map SHA-256 from the delivery message. No confidential company data.
2. Open the AXIOM-research-lab folder in Codex. Run `python3 verify_release.py --expected-manifest <delivery-digest>` (replace placeholder).
3. Paste the complete FIRST_TASK.md into a new thread. Only additive research is allowed. All shipped files are frozen; log proposed changes in SPEC_REVIEW.md and research/proposals/ rather than editing specs or manifests.
4. At handoff run `python3 verify_release.py --expected-manifest <delivery-digest> --allow-phase1`. If either check fails, stop and report the specific discrepancy. No automatic regeneration. See BASELINE_POLICY.md.
5. Owner/reviewer approval is needed before creating a separate successor model snapshot. AX-MDL-0000 stays intact; AX-MDL-0001 is reserved, not allocated. No Phase 2 proof or implementation until required approvals.

## Complete shipped repository map
| Path | Purpose |
|---|---|
| README.md | Setup and exact repository map |
| AGENTS.md | Codex standing research constraints and baseline freeze |
| FIRST_TASK.md | Six capped, additive Phase 1 deliverables |
| RESEARCH_CHARTER.md | Research thesis, architecture, workstreams and 90-day roadmap |
| BASELINE_POLICY.md | Immutable-by-workflow baseline and change control |
| CHANGELOG.md | Review history and releases |
| verify_release.py | Read-only manifest and membership validation |
| RELEASE_MANIFEST.json | AX-REL-0004 complete inventory/hash map (excludes own bytes) |
| GOVERNANCE_REVISION.json | AX-GOV-0001 governance revision and exact input hashes |
| specifications/ASSUMPTION_REGISTER.md | A01–A12 trust assumptions |
| specifications/THREAT_MODEL.md | Adversary/trust scope |
| specifications/PROPERTIES.md | Candidate P0–P8/P-SOUND dependencies and limits |
| specifications/POLICY_LOGIC.md | Provisional typed Datalog semantics and checker |
| specifications/OBSERVATIONS.md | O1–O8 observer and declassification boundary |
| specifications/TRANSITION_INVENTORY.md | T01–T20 and M-P0-01/02 plans |
| specifications/P0_COVERAGE_MATRIX.md | S01–S14 protected sink routes/witnesses |
| specifications/TCB_BUDGET.md | TCB01–TCB11 and proposed custom code ceilings |
| specifications/MODEL_REGISTRY.md | Immutable revision IDs and allocation procedure |
| specifications/MODEL_REVISION.json | Unchanged AX-MDL-0000 nine-input manifest |
| research/READING_LIST.md | Primary-source research starting points |
| research/CLAIM_REGISTER.md | C01–C12 proposed claims and evidence tiers |
| research/PRIOR_ART_STARTER.md | Initial comparison, possible research gap |
| research/PHASE1_DELIVERABLES.md | Exactly six filenames and individual/total word caps |
| decisions/D01_POLICY_LOGIC.md | Provisional initial logic choice |
| decisions/RESEARCH_GATES.md | G0–G4 scoped definitions, role owners, sign-off record |
| decisions/.gitkeep | Empty directory placeholder |
| experiments/EVIDENCE_PROTOCOL.md | Pins, manifests, caps and G2 evidence protocol |
| experiments/PROOF_HEADER_TEMPLATE.md | Proof/model-check evidence header |
| experiments/.gitkeep | Empty directory placeholder |
| proofs/.gitkeep | Empty directory placeholder; no proofs included |

**New files allowed during Phase 1 (not shipped in baseline):** the six deliverables named in FIRST_TASK.md and PHASE1_DELIVERABLES.md, plus optional linked research/proposals/, research/evidence/, research/appendices/ descendants. No shipped file is mutable in Phase 1.

## Integrity scope
Model baseline: AX-MDL-0000, unchanged since v0.3 (spec-only).
Governance revision: AX-GOV-0001, pinned evidence/gate rules, D01, constraints, templates and checker.
Release: AX-REL-0004, every shipped file tracked by content SHA-256 except the manifest itself. Its canonical map digest is anchored externally, not trusted solely because stored beside content. Git administrative metadata is not shipped. Integrity check is not a proof of host trust. No formal model runs, implementation, or human gate approvals have occurred.
