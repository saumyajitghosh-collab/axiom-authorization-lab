# Phase 1 deliverables and length caps (v0.4)
Caps are per handoff, not limits on evidence completeness. Report actual word counts; concise main docs, separate linked appendices with full underlying records and hashes. Raw papers are referenced, not copied. Use a deterministic word-count rule (whitespace-delimited nonempty tokens, include tables/headings) and record tool/command. If an essential item cannot fit, supply a short summary and linked appendix, disclose overage and seek approval rather than deleting assumptions/counterexamples.
| Deliverable | Main-document cap | Required contents |
|---|---:|---|
| research/LITERATURE_REVIEW.md | 4,000 words | Search date/method, sourced primary findings, assumptions, limits, disagreements, unresolved questions |
| research/PRIOR_ART_MATRIX.md | 1,500 words | At least five established approaches incl. CaMeL, PCA and close adjacent work; novelty not assumed |
| research/SPEC_REVIEW.md | 2,000 words | Proposed deltas to frozen A01–A12/P0–P8/P-SOUND, inventory T/S/O, identity/review binding, model revision/coverage gaps; link additive proposal text only; never edit shipped normative files |
| research/FORMAL_METHODS_DECISION.md | 1,500 words | Logic/tool alternatives, rationale, trust budget, version-pinning choices, evidence/manifest and limits |
| research/PHASE2_PLAN.md | 1,500 words | Sequenced work, proof obligations, mutant/positive controls, owners, gates and go/no-go |
| research/EXECUTIVE_HANDOFF.md | 500 words | Conclusions, most material open risks, G0/G1 status, decision needed |
| **Total main handoff** | **11,000 words** | Individual caps still apply |
Source bibliography/metadata, raw notes, mathematical formal definitions, machine artifacts, negative traces and detailed sink inventory excluded from summary caps; preserve referenced evidence untruncated, no concealment. G2 per-evidence summary cap remains 2,000 words, claim register row 150 words, runtime certificate 64 KiB / 4096 steps. Phase 1 is research and spec work only; no claimed executable proof or implementation until authorized next phase.

**Exact output contract:** the six rows above are the only named main files; do not write a seventh report or edit existing files. Optional additive research/proposals/, research/evidence/, research/appendices/ files exempt from main handoff cap, linked explicitly. Include externally anchored pre/post release checks and word counts in EXECUTIVE_HANDOFF.md. BASELINE_POLICY.md governs all changes.
