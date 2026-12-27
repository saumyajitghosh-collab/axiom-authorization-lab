# Prior-art addendum v0.6 — The Gate Symphony

Additive to `research/PRIOR_ART_MATRIX.md` (v0.5). Added after the v0.5 review
pointed out that the author's own paper is the closest prior art and was not
cited.

## Source

Saumyajit Ghosh (2026), *The Gate Symphony: Deterministic Logic-gate
Architectures for Constraining Autonomy in Agentic AI Systems*, SSRN abstract
7255542, DOI 10.2139/ssrn.7255542, written 9 August 2026, posted 13 August
2026, 35 pages. Checked 2026-12-27 against the SSRN abstract page.

## What it already establishes (per the abstract)

- A deterministic control plane of Boolean gates between agent cognition and
  action execution, implemented as verifiable code, not learned components.
- An autonomy lattice and an attenuation operator (DENY < OBSERVE < SIMULATE <
  PROPOSE < PARAMETER-BOUNDED EXECUTE < EXECUTE), with "minimum authority wins".
- A formalisation in Boolean algebra and a **no-autonomous-path** theorem:
  for a well-formed gate network, no assignment of agent-controlled inputs
  reaches the protected output.
- Provenance classes (agent, system, human), a fail-closed evaluation rule, and
  a type-level provenance separation argument.
- A post-trade settlement case study: an agent may propose standing
  settlement instruction (SSI) routing decisions but cannot execute them.
- Executed evidence: 14 deterministic tests, exhaustive enumeration of 576
  abstract control states, 50,000 seeded randomised authorisation cases and
  152,285 capability mutation/revocation/expiry checks, zero violations.

## Overlap with AXIOM

| Gate Symphony | AXIOM |
|---|---|
| no-autonomous-path theorem (Boolean algebra) | P0 complete mediation, T15 bypass attempt, M-P0-01/02 mutants |
| attenuation lattice, monotonic authority | least privilege, capability consumption (decision record) |
| fail-closed evaluation | deny on invalid, stale, ambiguous or unavailable input |
| SSI routing case study | synthetic maker-checker release |
| provenance classes | A09 trusted review surface, P8 review-to-sign binding |
| 14 tests, 576 states, 50k random, 152k mutation checks | prototype suite, mutation controls, evidence manifests |

## What AXIOM adds, if anything (hypothesis, not a novelty claim)

1. A **machine-checked** policy model: `check_sound` in Lean (AX-MDL-0001)
   proving that an accepted certificate only contains derivable atoms.
2. An explicit **assumption register** A01–A12 and claim register with evidence
   tiers, rather than a single theorem statement.
3. A **trusted review-to-sign relation** (P8) with canonical rendering and
   view-digest binding, stated as a property with a counterexample.
4. An explicit **observation boundary** O1–O8 and declassification rule.
5. Negative results recorded as first-class evidence (CR01–CR06).

## What the two share as limits

Both are conditional guarantees about an architecture: neither proves that a
proposal is correct, that the policy is wise, that the host is uncompromised,
or that all channels are modelled. The Gate Symphony's own "what the theorems
do and do not say" section says the same.

## Consequence for the claim register

The composition claim in `research/PRIOR_ART_MATRIX.md` must now be read
against Gate Symphony: any sentence about "AI proposes, boundary disposes" is
prior art from August 2026. AXIOM's possible contribution is narrower — the
machine-checked model, the assumption and claim registers, and the
review-to-sign and observation properties — and it is still a hypothesis.
