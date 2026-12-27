# Phase 1 prior-art matrix — AXIOM

Deliverable 2 of 6. Search date: 2026-12-27. Comparison only; no novelty claim is made and none is assumed. Sources were checked on the search date as described in LITERATURE_REVIEW.md.

## 1. Comparison table

| Prior work | Core idea | What it guarantees, and what it assumes | Overlap with AXIOM | Possible gap AXIOM could test |
|---|---|---|---|---|
| **CaMeL** (Debenedetti et al. 2025, arXiv:2503.18813; SaTML 2026) | Privileged LLM writes a program; quarantined LLM parses untrusted data; an interpreter propagates capabilities and enforces policies at tool calls | Untrusted data cannot steer control or data flow; assumes the interpreter and policy code are trusted; does not defend text-to-text attacks; research artefact, authors note it may contain bugs | The "AI proposes, boundary disposes" shape; capability tags; a trusted interpreter | No machine-checked invariant, no two-person release, no trusted review-to-sign binding, no effect-level complete mediation |
| **Proof-carrying authentication / authorization** (Appel–Felten 1999; Bauer–Schneider–Felten 2001; Garg–Pfenning 2010) | Requester supplies a formal proof that policy entails access; a small trusted checker verifies it; PCFS exchanges proofs for capabilities | Soundness of the checker; assumes a trusted policy, proof logic and checker; proofs bound to a fresh challenge and state | The proof-carrying request, the untrusted-prover/trusted-checker split (A06, P-SOUND), decision–effect separation (P0, P3) | None of these couples a proved authorisation to an atomic effect with a unique ID, a two-person rule and a trusted display; PCFS predates the AI-proposer threat |
| **Capability systems and reference monitors** (Anderson 1972; Lampson 1973; Saltzer–Schroeder 1975; Dennis–Van Horn 1966; Miller 2006) | A monitor mediates every access; capabilities carry authority; complete mediation, least privilege, fail-safe defaults | If the monitor is always invoked and tamper-proof, no unauthorised access occurs; assumes the monitor, its configuration and the substrate | P0, A03, TCB_BUDGET, the decision witness W as a consumed capability | Principles are design rules, not theorems; AXIOM must make complete mediation a machine-checked invariant with a named bypass attempt (T15) |
| **Verified kernels** (seL4: Klein et al. 2009; Murray et al. 2013) | Refinement proof from abstract spec to C; information-flow proof (nonleakage) preserved by refinement | Functional correctness and nonleakage for the C code; assumes compiler, assembly, hardware, boot code; timing channels excluded; restricted configuration (no DMA) | The standard for G3 refinement, the shape of A03, the explicit timing exclusion, the idea of a bounded trusted base | Does not address authorisation policy, human approval or an adversarial AI proposer; shows the cost of a refinement proof, which AXIOM's 90-day scope cannot match |
| **Policy languages and analysers** (Cedar: Cutler et al. 2024; SecPAL: Becker–Fournet–Gordon 2010; Zelkova: Backes et al. 2018) | Declarative policies with proved semantics: default-deny, forbid-overrides-permit, validation soundness (Cedar in Lean); Datalog-with-constraints semantics (SecPAL); SMT analysis (Zelkova) | A decision for a request against a policy set; assumes the request and the policy store are authentic; Cedar's implementation is differential-tested against the Lean model, not refined | D01's fragment, forbid precedence, P-SOUND, the evidence style (Lean model plus differential testing) | They decide policy, not effects: no atomic commit, no state version, no replay or revocation semantics, no reviewer binding |
| **Information-flow and noninterference** (Goguen–Meseguer 1982; Rushby 1981, 1992; Volpano et al. 1996; Sabelfeld–Myers 2003; Sabelfeld–Sands 2009) | Low observations are independent of high inputs; unwinding conditions; declassification as a policy object | Noninterference relative to a defined observation set; timing and covert channels usually excluded | P5, O1–O8, the explicit declassification rule D | Provides definitions, not an implementation; termination sensitivity and declassification remain to be chosen for the AXIOM model |
| **Trusted display / WYSIWYS** (Jøsang et al. 2008; OWASP transaction-authorisation guidance and MASWE-0025; ESORICS 2019 user study) | The signer must see the bytes they sign; a trusted path from the review surface to the signing key | Binding of rendered view, challenge and signed digest; assumes a trusted review surface; the human check is empirically weak | P8, A09, the "no AI summary is authoritative" rule | Informal guidance, no machine-checked relation between render(r), digest(r) and the executed envelope |
| **Threshold and multi-party approval** (FROST: Komlo–Goldberg 2020; classical dual control) | k-of-n authorisation by distinct principals; two-person rules in financial controls | One key cannot act alone; assumes distinct human control of keys, which is an organisational fact | P2a/P2b, the maker–checker rule | Threshold cryptography proves nothing about whether two keys are two people; AXIOM states this as A02 rather than proving it |
| **AI-agent injection defences** (Willison 2023; AgentDojo: Debenedetti et al. 2024) | Prompt injection is a control-flow attack; benchmarks measure attack success rate | Empirical measurements, not guarantees | The threat model's adversary (arbitrary AI-generated requests) | Benchmarks are evidence of failure modes, not of safety; no formal boundary |

## 2. Where the composition might be new

The honest hypothesis is a **composition**, not an invention:

> A machine-checked authorisation invariant (P1, P2, P3) that is bound to an atomic effect (P0), a trusted review-to-sign relation (P8) and an explicit observation boundary (P5), under a named assumption register, with an AI adversary that may propose arbitrary requests.

Each component has prior art (table above). What this search did not find is a system that puts the four together and proves the joint invariant. That is a statement about the search, not a claim of novelty.

## 3. Negative-novelty scenarios to test first

1. If a Cedar-style Lean model plus a trusted-display argument is already published for payment release, the composition claim collapses to an engineering integration.
2. If an existing verified authorisation kernel already models a consumed decision witness and atomic commit, P0/P3 add nothing.
3. If the trusted-review literature already formalises render/digest binding (rather than describing it), P8 is prior art.
4. If no result survives, the contribution is an evidence-graded case study and a negative result — which is a legitimate Phase 1 outcome and must be recorded in the claim register, not hidden.

## 4. What the matrix does not establish

It is not exhaustive: nine clusters, abstract-level for some paywalled items, one search date. It does not measure how close any system is to AXIOM's scope beyond what the abstracts and papers state. Phase 2 must re-run the search with a citation-graph crawl before any novelty sentence goes into a paper.

## 5. Closest overlaps, ranked

1. **Cedar + trusted display + PCA request.** The nearest engineering stack: a proved policy engine, a review screen, a proof-carrying request. Missing pieces are the atomic effect, the two-person rule and the observation boundary.
2. **CaMeL.** Nearest to the AI threat model, furthest from the authorisation invariant: its enforcement is a trusted interpreter, not a proved one.
3. **PCFS.** Nearest to the decision/effect separation and capability consumption; no human approval, no AI proposer, no noninterference.
4. **seL4 information flow.** Nearest to a machine-checked confidentiality result for real code; no policy language, no approval workflow.
