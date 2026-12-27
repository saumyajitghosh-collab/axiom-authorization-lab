# Phase 1 literature review — AXIOM

Deliverable 1 of 6. Search date: 2026-12-27. Phase 1 research note, additive only; no shipped file was edited and the frozen baseline AX-MDL-0000 / AX-GOV-0001 / AX-REL-0004 is unchanged.

## 1. Scope and search method

**Question.** Which security properties stay invariant when an AI adversary may propose arbitrary requests, knows every public design document and observes only the declared outputs; and what can honestly be proved about a small deterministic authorization boundary at an enterprise trust boundary?

**Sources searched.** Publisher pages and DOI records (ACM, IEEE, Springer), arXiv abstracts, official standards and tool documentation (NIST CSRC, Lean, TLA+, seL4, Cedar), and project repositories. All searches were run on 2026-12-27 and every citation below was checked against its publisher page, DOI record or arXiv abstract on that date, unless marked *inherited* (taken from the frozen reading list and not re-opened).

**Representative queries.** "proof-carrying authorization system"; "Cedar authorization language OOPSLA 2024"; "seL4 noninterference information flow enforcement"; "what you see is what you sign trusted display"; "SecPAL design and semantics"; "Anderson reference monitor 1972"; "Lean 4 latest release"; "TLA+ tools latest release"; "CaMeL defeating prompt injections by design".

**Inclusion.** Peer-reviewed papers, standards, maintained official documentation. **Exclusion.** Marketing pages, secondary summaries, and blog posts except where the post is the origin of a term (prompt injection).

**Limits.** This is not a systematic review: no fixed protocol, no exhaustive database scan, no citation-graph crawl. Some paywalled full texts were read at abstract level only; any claim resting on proof detail not visible in the abstract is marked *abstract-level*. The review is time-stamped: tool versions and release dates were true on 2026-12-27 and will age.

**Labels.** *Established* = published and treated as a result by the source; *claimed* = the source's own assertion; *abstract-level* = verified only from the abstract; *unverified* = not checked.

## 2. Information-theoretic security

Shannon (1949), *Communication Theory of Secrecy Systems*, Bell System Technical Journal 28(4), 656–715, defines perfect secrecy: a ciphertext C gives no information about the message M, formally P(M = m | C = c) = P(M = m) for every m and every c with P(C = c) > 0, equivalently H(M | C) = H(M). Under this definition, perfect secrecy requires the key to be at least as large as the message (H(K) ≥ H(M)); a one-time pad with an independent, uniform, single-use key of message length achieves it. The model assumes the adversary knows the system.

Three limits matter for AXIOM. (i) Perfect secrecy is confidentiality only: the one-time pad gives no integrity, and an adversary who can modify ciphertext is undetected. (ii) It assumes the key is distributed, stored and never reused; reuse leaks. (iii) It says nothing about metadata, traffic analysis, endpoints or the host. Shannon's own analysis (unicity distance, redundancy) shows that beyond a certain length the key must be as long as the message; no short-key scheme can achieve the property. Nothing in the literature offers information-theoretic *authentication* with public keys: a MAC needs a shared secret, and public-key signatures are computational.

Consequence for AXIOM: assumption A12 is correctly narrow. It supports the claim C01 only; P0–P8 rest on logical invariants and named computational assumptions (A01), never on unconditional secrecy.

## 3. Computational security and post-quantum standards

Computational security is stated as a game: an adversary with bounded resources wins with probability that is negligible in a security parameter, given a named hardness assumption. Definitions such as IND-CPA and IND-CCA2 for encryption, and UF-CMA/EUF-CMA for signatures, are standard; every reduction is conditional on the assumption it names. This is the discipline AXIOM's A01 must follow: signature unforgeability and digest collision resistance are computational facts about named schemes, parameters and entropy, not theorems about the design.

The NIST post-quantum standards are final: FIPS 203 (ML-KEM, module-lattice key encapsulation), FIPS 204 (ML-DSA, module-lattice signature) and FIPS 205 (SLH-DSA, stateless hash-based signature), published 2024. Their security rests on lattice problems (MLWE, SIS) or hash-function properties, and on correct implementation. Quantum-resistant does not mean unconditionally secure, and a standardised scheme does not remove implementation risk. For AXIOM the practical reading is: use these primitives only through reviewed libraries, pin versions and parameters, and record the assumption in the claim register rather than in prose.

## 4. Proof-carrying authentication and authorization

Appel and Felten (1999), *Proof-Carrying Authentication* (ACM CCS), introduced the pattern AXIOM copies: the requester supplies a formal proof that the policy entails the requested access; the server runs a small trusted checker. Their logic is undecidable, which is acceptable because proof *search* is the requester's problem and proof *checking* is not. Signatures appear as inference rules.

Bauer, Schneider and Felten (2001), *A Proof-Carrying Authorization System* (Princeton TR-638-01; LICS 2001 short presentation), added goals, sessions, a module system, iterative authorization and a fresh challenge identifier to stop proof replay, and a way to hide policy fragments from unauthorised clients. Their abstract states the key division plainly: the client constructs proofs, the server only checks that a proof is valid, which is not difficult even in an undecidable logic.

Garg and Pfenning (2010), *A Proof-Carrying File System* (IEEE S&P), pushed the idea to a real file system. Their BL logic combines the "says" modality, time intervals and state predicates; a trusted verifier checks a proof once and exchanges it for a signed capability ("procap"), which is then checked in microseconds. They prove that capability-based enforcement is sound with respect to direct proof checking, and note that per-access proof checking costs tens to hundreds of milliseconds — too slow at request time.

Lessons for AXIOM: (a) separate untrusted proof discovery from a small trusted checker (A06, P-SOUND); (b) bind a proof to a fresh challenge, a snapshot and a state version (P4, P8); (c) a proof is a decision input, not the effect itself, so the decision must be consumed exactly once (P0, P3); (d) even a proved authorization says nothing about whether the action is wise (P1's stated limit).

## 5. Policy logics and authorization languages

Abadi, Burrows, Lampson and Plotkin (1993), *A Calculus for Access Control in Distributed Systems* (ACM TOPLAS 15(4)), introduced the "says" operator and the delegation idiom A controls s = (A says s) ⇒ s; authority is a relation between principals.

SecPAL (Becker, Fournet and Gordon, 2010, Journal of Computer Security 18(4), 619–665) is the closest formal relative of AXIOM's D01 fragment. Policies are Datalog-style clauses with constraints; the semantics has three deduction rules; delegation ("can say") has a depth flag; negation is allowed only in authorization queries, not in assertions, which keeps evaluation decidable and tractable; they prove soundness, completeness and termination under syntactic safety conditions and report polynomial data complexity.

Cedar (Cutler et al., 2024, Proc. ACM Program. Lang. 8(OOPSLA1)) is the most relevant industrial example. Cedar is default-deny, forbid-overrides-permit and deterministic; its authors formalised it in Lean and proved forbid-trumps-permit, default-deny, explicit-allow, sound slicing and validation soundness; they gave a sound, complete and decidable SMT encoding; and they implemented it in Rust, using differential random testing against the Lean model, which found nearly two dozen bugs. This is the template for AXIOM's evidence: a Lean model, a proof of soundness, and a differential test against the implementation — while still labelling the implementation "tested", not "refined".

Zelkova (Backes et al., 2018, FMCAD) applies SMT-based semantic analysis to AWS IAM policies: a policy *analysis* tool, not a runtime mediator. Li and Mitchell (2003, PADL), *Datalog with Constraints: A Foundation for Trust Management Languages*, is the trust-management lineage that SecPAL builds on.

Assessment of D01. The finite, typed, function-free, nonrecursive positive fragment with an independently evaluated forbid rule is a defensible first kernel: it is small, its least-fixed-point semantics is standard, and its proof obligations (P-SOUND, P-COMP) are the right ones. The cost is expressiveness — no delegation, no recursion, no negation in rules — and the design compensates with trusted fact atoms (approved, active, fresh, current, unused, policyVersion). The known difficulty (SecPAL's paper makes the point explicitly) is that negation plus recursion costs decidability; D01 avoids both in rules. Nothing here is novel; the novelty question is the composition (section 11).

## 6. Reference monitors, capabilities and complete mediation

Anderson (1972), *Computer Security Technology Planning Study* (ESD-TR-73-51), set the three requirements on a reference validation mechanism: it must be tamper-proof, always invoked, and small enough to be analysed and tested. Lampson (1973), *A Note on the Confinement Problem* (CACM 16(10), 613–615), showed that confinement cannot be proved without also addressing covert channels. Saltzer and Schroeder (1975), *The Protection of Information in Computer Systems* (Proc. IEEE 63(9)), named complete mediation, least privilege, fail-safe defaults, separation of privilege, open design, economy of mechanism and psychological acceptability.

seL4 (Klein et al., 2009, SOSP) is the strongest existence proof that a kernel implementation can be functionally verified by refinement from an abstract specification to C. It assumes the compiler, assembler, boot code and hardware are correct. Murray et al. (2013, IEEE S&P) extended this to information flow: they prove a variant of intransitive noninterference ("nonleakage") for the 8,830 lines of C that implement seL4, explicitly assume correctness of compiler, assembly, hardware and boot code, restrict DMA, and state that fine-grained timing channels are outside the model. The proof is preserved by refinement, which is why an abstract theorem reaches the C code.

The capability lineage runs from Dennis and Van Horn (1966, CACM) through object-capability systems (Miller, 2006, *Robust Composition*, PhD thesis). A capability is an unforgeable reference that carries authority; AXIOM's decision witness W is a capability in this sense — an object the monitor mints and consumes.

Reading for AXIOM: P0 is Anderson's "always invoked" made a theorem; A03 is its deployment side; TCB_BUDGET is Anderson's "small enough to be analysed" made a number; A06 is the "tamper-proof" side. The 800-line verifier and 2,500-line enforcement budgets are in the same range as the small-verifier literature but are unvalidated until a real implementation exists.

## 7. Noninterference and declassification

Goguen and Meseguer (1982, IEEE S&P) introduced noninterference: a system is secure if what a low-level observer sees is unaffected by high-level inputs. Rushby (1981, SOSP; 1992, SRI CSL-92-02) gave the unwinding conditions used to prove it compositionally and the channel-control policies that go with them. Volpano, Irvine and Smith (1996, Journal of Computer Security) gave a sound type system for a simple imperative language; Sabelfeld and Myers (2003, IEEE JSAC 21(1)) survey the language-based field, including the distinction between termination-insensitive and termination-sensitive definitions. Sabelfeld and Sands (2009, Journal of Computer Security), *Declassification: Dimensions and Principles*, give the vocabulary for controlled release — what is released, by whom, when, where.

AXIOM's P5 and O1–O8 follow this literature: the observation set is the security-relevant part, and anything outside it (timing, power, cache) is explicitly excluded. Two points from the sources are worth carrying into Phase 2. First, termination sensitivity is a real choice: seL4's nonleakage does not hide the occurrence of other partitions' transitions because the schedule is public. Second, declassification is a first-class policy object, not a permission on an ordinary allow — which is what OBSERVATIONS.md already says (D is empty across tenants).

## 8. Trusted display and what-you-see-is-what-you-sign

WYSIWYS is the property that the bytes signed are the bytes the signer saw. Jøsang and colleagues (2008), *Robust WYSIWYS*, argue that the property depends on the integrity of the display and signing platform and propose an out-of-band check (camera plus OCR comparing the displayed document with the digital one) to make it independent of the general-purpose host. OWASP's transaction-authorisation guidance and its MASWE-0025 entry on trusted confirmation paths describe the same requirement for payments: a trusted display, a challenge bound to the exact transaction, and a confirmation that cannot be produced by malware on the host.

An ESORICS 2019 user study (100 online-banking customers; *Where to Look for What You See Is What You Sign?*) is a warning about the human step: an attack that replaced the beneficiary's account number and showed the fraudulent details on the confirmation page was highly effective, and a majority of participants did not verify the transaction at all. The property AXIOM can prove is therefore only the machine part — render(r) is the canonical envelope, and the signed digest binds to it — not that a human read it. A09 and P8 already say this; the study supports keeping the disclaimer.

## 9. Verification tools and their limits

Lean 4 (de Moura and Ullrich, 2021, CADE) is a dependent type theory with a small trusted kernel; proofs are checked by that kernel, `#print axioms` reports the axioms a theorem depends on, and `native_decide` trusts the compiler (a TCB addition to declare). Lean 4.37.1 was released 2026-12-17 (4.38.0-rc2 on 2026-12-19); these are observations for the pinning record, not a pin.

TLA+ (Lamport, 2002, *Specifying Systems*) is a temporal logic of actions with an explicit-state model checker, TLC. TLC is bounded: it explores a finite state space under stated constants, and a pass says nothing beyond those bounds. The TLA+ tools 1.8.0 ("Clarke") was released 2026-12-16; the Eclipse Toolbox is no longer actively maintained and the command-line tools and VS Code extension are recommended. TLAPS can check proofs but is heavier.

Alternatives considered: Coq/Rocq, Isabelle/HOL, F*, Dafny (good automation, smaller trusted kernel story varies), Alloy (relational, bounded), SPIN (model checking), Tamarin and ProVerif (symbolic protocol verification, relevant to the challenge/signature exchange but not to policy invariants). CompCert (Leroy, 2009, CACM 52(7)) and IronFleet (Hawblitzel et al., 2015, SOSP) are the standard reminders that verification is always relative to a trusted base: a compiler, a runtime, a specification.

The gap that remains everywhere in the literature is the last step: a proof about a model says nothing about the code that runs unless a refinement or a conformance argument connects them. seL4 closed it with a refinement proof; Cedar closed it with differential testing and called the result tested.

## 10. AI-agent security prior art

Prompt injection (Willison, 2023) names the class of attacks in which untrusted text influences an LLM agent's control flow; the Dual-LLM pattern proposes separating a privileged model that sees trusted instructions from a quarantined model that reads untrusted data. CaMeL (Debenedetti et al., 2025, arXiv:2503.18813; SaTML 2026) builds this into a system: a privileged LLM writes a program, a quarantined LLM parses untrusted data, an interpreter propagates capabilities (provenance plus allowed readers) and enforces policies at tool calls. Its own paper lists what it does not do: it does not defend text-to-text attacks, and it does not remove the human from ambiguous decisions. Its public artefact states that the implementation is a research artefact and may contain bugs. AgentDojo (Debenedetti et al., 2024, NeurIPS Datasets and Benchmarks) is the benchmark for such attacks and defences.

For AXIOM the reading is direct: the agent is untrusted input, not a component of the boundary; CaMeL is the closest prior art to the "AI proposes, monitor disposes" architecture, and it stops at the tool-call boundary, which is where AXIOM's P0, P2 and P8 begin.

## 11. What the sources disagree about, and what they do not claim

- **What noninterference means.** Termination-insensitive and termination-sensitive definitions, and transitive versus intransitive policies, differ in what they promise; seL4 chose a nonleakage variant because a static schedule is public. AXIOM must choose explicitly (O8 leaves it open).
- **How far verification reaches.** seL4 reaches C by refinement; Cedar reaches Rust by testing; both are honest about the difference. A claim of "verified" without a refinement argument is not supported by any source here.
- **What WYSIWYS can promise.** The literature is clear that the display and signing platform must be trusted; the user study shows the human check is weak. A theorem about render/sign binding is not a theorem about comprehension.
- **Perfect secrecy.** No source offers information-theoretic authentication with public keys, or perfect secrecy with short keys, or secrecy against an adversary who sees the endpoint.
- **Novelty.** None of these sources claims to solve "AI-era security" as a whole; each proves a scoped property under assumptions. No source found in this search combines (i) a machine-checked authorisation invariant, (ii) a trusted review-to-sign binding and (iii) an explicitly modelled AI adversary proposing requests. That is an observation about this search, not a novelty claim.

## 12. Follow-up questions for Phase 2

1. Can P-SOUND be proved in Lean 4 for the D01 fragment with a bounded certificate decoder, and what are the resulting checker size and proof size against the 800-line budget?
2. Which noninterference variant is provable for the synthetic model — termination-insensitive nonleakage with a public schedule, as in seL4 — and what must O8 then say?
3. Does the composition of a PCA-style proof-carrying request with P8's trusted-review binding leave a gap (a valid proof presented to a signer who sees a different envelope)?
4. What is the weakest assumption set under which P2b (two distinct humans) can be stated, and can an enrolment attestation be modelled as a fact without making A02 circular?
5. Is there a published system that combines trusted review-to-sign binding with machine-checked authorisation invariants? (Searched on 2026-12-27; not found. Unresolved.)
6. How should the TCB budget treat a Lean-generated checker (extracted code) versus a hand-written one?

## 13. Mapping to the frozen specification

| Source | What it supports in AXIOM | What it does not support |
|---|---|---|
| Shannon 1949 | C01; A12's narrow scope | any integrity, any endpoint or metadata claim |
| FIPS 203/204/205 | A01 as a named, conditional assumption | unconditional security; implementation correctness |
| Appel–Felten 1999; Bauer et al. 2001 | A06, P-SOUND, the proof-carrying request | a policy that is correct, or a request that is wise |
| Garg–Pfenning 2010 | decision/effect separation, P0, P3 | a policy language for AXIOM; that is D01's job |
| SecPAL 2010; Cedar 2024; Zelkova 2018 | D01 as a restricted fragment; forbid precedence; validation | delegation or recursion in the first model |
| Anderson 1972; Saltzer–Schroeder 1975 | P0, A03, TCB_BUDGET, A06 | that a budget alone makes code correct |
| seL4 (2009, 2013) | the refinement standard; A03's shape; the timing exclusion | anything about a general-purpose host |
| Goguen–Meseguer 1982; Rushby 1992; Sabelfeld–Sands 2009 | P5, O1–O8, the declassification rule D | a decision on termination sensitivity, which is still open |
| WYSIWYS literature; OWASP guidance | P8, A09 | that a human read the screen |
| Lean 4; TLA+ | the evidence tools for G2 | a proof of the implementation without refinement |
| CaMeL 2025; AgentDojo 2024 | the threat picture: the agent is untrusted input | any part of the monitor boundary |

The mapping is the honest state after Phase 1: every property in the frozen catalogue has a literature parent, and every gap the literature names (termination sensitivity, refinement, the human step) is a stated open item, not a hidden one.
