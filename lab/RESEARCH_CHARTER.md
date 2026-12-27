# AXIOM — initial research charter

## Question
Which security properties can remain invariant even when an AI adversary proposes arbitrary actions, knows all algorithms, observes allowed outputs, and adapts its strategy? How can we enforce them practically at an enterprise trust boundary, while honestly stating which protections depend on physical or computational assumptions?

## Why mathematics
Perfect secrecy: for message M and ciphertext C, I(M; C) = 0 means seeing C provides no information about M, even to an unbounded observer, in the defined model. A correctly used one-time pad with independent uniform secret key material of message length illustrates this theorem. It is not authenticating, needs secure key distribution and never permits key reuse. Endpoints and metadata are separate problems.
Computational secrecy and signatures: express adversarial advantage as negligible in a security parameter under explicitly named assumptions; review NIST ML-KEM, ML-DSA and SLH-DSA. Quantum-resistant does not mean unconditionally secure.
Logic: prove invariants of a state machine and reference monitor for all allowable transitions, not merely a sample of attack prompts.
Information flow: prove that changes in a high-security input cannot change low-security observations absent an explicit declassification rule. Timing, length, resource use and logs must either be included in observations or explicitly excluded.

## Architecture hypothesis (v0.2; see dedicated specification files)
Untrusted human/AI application -> typed request -> deterministic reference monitor -> authenticated, least-privilege authorization and proof validation -> atomically committed authorized action -> integrity-protected audit event.

- Complete mediation P0 applies to effects independently of transition names, including read/emission, admin, policy and recovery routes.
- Separate proof discovery (untrusted AI may help generate a proof) from proof checking (small reviewed verifier); permit proof plus independently evaluated deny and fixed guards, per POLICY_LOGIC.md.
- Bind each decision to the exact canonical request, action, resource, identity, beneficiary, policy version, state version, time bounds and unique request ID.
- Deny on invalid, stale, ambiguous, unverified or unavailable proof/context. This may sacrifice availability.
- Use standard signatures/authenticated channels and hardware/key isolation where appropriate. Cryptographic security and policy correctness are different obligations.
- Prove the policy engine separately from the application, then establish how implementation conforms and whether complete mediation holds.
- P8 requires a trusted canonical review view and same-payload confirmation/signature; a model-generated summary has no approval authority. Distinct subject IDs rely on organizational enrolment A02; distinct keys alone do not establish different humans.
- Explore capability delegation with attenuation and revocation, tenant noninterference, thresholds/separation of duties, and verifiable audit commitments.
- Keep the boundary independent of all prompt instructions. Proving a policy permits a request does not prove the underlying business decision is wise or that authorized parties were honest.

## Research workstreams
| Stream | Question | Candidate tools/methods |
| --- | --- | --- |
| 1 Mathematical foundations | What unconditional properties are possible under what resource tradeoffs? | Information theory; finite probability; security games; Shannon; secret sharing |
| 2 Cryptography | What realistic assumptions and interoperability constraints remain? | NIST PQC; authenticated encryption; signatures; standard libraries; cryptographic agility |
| 3 Authorization | Can any untrusted proposal be accepted only if a precise policy permits it? | Proof-carrying authorization; Lean 4; compare Cedar and capability systems |
| 4 Distributed state | Can concurrent executions, retry, stale approval and revocation violate safety? | TLA+/TLC finite model; inductive proof; atomic version checks |
| 5 Privacy | What low-level observations can reveal protected information? | Noninterference, explicit declassification, data minimization |
| 6 Implementation assurance | Does running code implement the proven model, with no bypass? | Small trusted core; memory-safe implementation; refinement, differential and property tests; audit and fault injection |
| 7 Frontier | Where could AXIOM add something not already in prior literature? | Compare proof-carrying authorization, verified policy engines, capability kernels and recent research. Novelty is an open question, not a claim. |

## First demonstrator
Synthetic institutional cash transfer/settlement release with a maker, checker and agent. The AI may propose or explain a transfer but has no authority to release it. A release requires two distinct eligible canonical subject IDs (organizational independence is conditional on A02) with trusted review/confirmation and signatures bound to the exact canonical action and policy/state/identity version. The system must atomically validate and commit one release; revocation or state change invalidates stale approvals. A synthetic client A cannot read client B's sensitive record through permitted APIs. Explicitly distinguish modeled application-level observations from timing/hardware leakage.

Compare an ordinary authorization workflow with the prototype under the same synthetic requests. Measure decision correctness against formal oracle, false grants/false denies, proof-checking latency, throughput, state-space coverage, audit completeness, and invariant failures. A missing or invalid input must deny; at least one lawful release must succeed. No external targets or real funds.

## 90-day research roadmap (proposed, not a commitment)
- Weeks 1–2: systematic literature review, precise problem, assumption ledger, novelty matrix.
- Weeks 3–4: formal threat model, policy logic, first state transitions and proof obligations, counterexample review.
- Weeks 5–6: finite model checks for replay/concurrency/revocation and machine-checked authorization invariant. Pin tool versions and record exact outcomes; no holes in the asserted theorem.
- Weeks 7–9: small local reference implementation using standard libraries. Model-to-code correspondence tests, legitimate/invalid fixtures, synthetic privacy analysis. Never equate testing with refinement proof.
- Weeks 10–12: independent review of assumptions, proof, code and residual risks; performance benchmarks; publishable white paper draft only after authorization. Decide whether to continue based on evidence.

## Stop conditions and evidence tiers
G0: scoped threat model and prior-art matrix accepted.
G1: formal spec, positive case, and nonvacuous obligations accepted.
G2: property-specific evidence and independent proof/model checks recorded with pinned tool versions, exact commands, hashes, UTC date, coverage, positive/negative controls, length bounds and no hidden proof gaps; see experiments/EVIDENCE_PROTOCOL.md.
G3: verified model-to-implementation relationship (or explicitly narrower tested prototype), no unresolved high-severity synthetic findings.
G4: independent specialist review, reproducible results and evidence-graded report. Not a production certification.

Candidate claims must remain labelled proposed until their appropriate proof/check passes. A finite exhaustive check is only exhaustive for its bounds. A proof of a model says nothing about unmodeled side channels or compromised trust anchors. Cryptographic reductions are conditional. Experiments demonstrate only observed behavior.

Phase 1 review must compare CaMeL, explicit proof-carrying authorization, Rushby, Saltzer–Schroeder, Abadi, SecPAL, Cedar and Zelkova; a possible contribution is composition of already established techniques, not a presumed invention.

## v0.3 evidence scaffolding
The detailed normative definitions of done and sign-off roles are in decisions/RESEARCH_GATES.md; all pending. Each gate's status is claim-scoped, not a blanket system guarantee. Before Phase 2, use the transition inventory, P0 sink matrix, TCB budget, immutable model revision manifest and evidence templates; follow the caps in research/PHASE1_DELIVERABLES.md. Keep v0.2 properties unchanged.

## v0.4 Phase 1 freeze
All shipped baseline files are immutable by workflow. Six additive deliverables only, including SPEC_REVIEW.md for proposed changes. The model, governance, and complete release hashes are independently checked before and after Phase 1; only an explicitly approved separately versioned successor can adopt a delta. See BASELINE_POLICY.md.
