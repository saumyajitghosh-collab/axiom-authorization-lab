# Phase 1 specification review — proposed deltas

Deliverable 3 of 6. Date: 2026-12-27. **Review only; nothing in the frozen baseline was edited.** Each item is a proposal for the sponsor and a reviewer to accept or reject in a separately versioned successor (MODEL_REGISTRY.md, BASELINE_POLICY.md). All items carry decision **pending**.

## 1. Method

Read A01–A12, P0–P8 and P-SOUND, T01–T20, S01–S14, O1–O8, the threat model, D01/POLICY_LOGIC, TCB_BUDGET and the claim register. For each proposal: the source location, the current wording, the proposed replacement text, the reason, and the effect on assumptions and dependencies. No hash was refreshed; the release check passed before this file was written and is recorded in EXECUTIVE_HANDOFF.md.

## 2. Proposed deltas

| ID | Target | Current wording (abbreviated) | Proposed text | Impact / dependencies |
|---|---|---|---|---|
| SR-01 | PROPERTIES P4 | "approval, policy and identity versions and revocation status valid at the commit linearization point" | Add: "the signing credential of every approval is active (not revoked or rotated) at that same point; a credential revoked before it invalidates any approval signed by it." | A01, A02, A08 already listed; adds a G3 negative test; S08 already covers credential administration |
| SR-02 | PROPERTIES P0 | "an actual monitor decision event with W binding that exact effect … consumed by the effect-bearing transition" | Define the object: "a decision record D = (decisionID, r, e, snapshot digest, checker verdict) is created only by a monitor-owned transition; the transition delivering e consumes D once, recorded atomically in consumedIDs." | P3, S09; no new assumption; sharpens T05/T15 |
| SR-03 | ASSUMPTION_REGISTER A05 | "Canonical request encoding is injective over security-relevant typed fields; parser/renderers agree" | Add: "render(r) is a deterministic, injective, loss-free projection of the same envelope (exact amount in minor units, currency, beneficiary, versions, expiry); digest(render(r)) is domain-separated from digest(r)." | P8, A09; gives the P8 counterexample a formal target |
| SR-04 | PROPERTIES | P-SOUND is stated only in POLICY_LOGIC.md | Add a restated P-SOUND to the property catalogue with assumptions A04, A06, A11, matching C12. | Traceability only; no change of content |
| SR-05 | OBSERVATIONS O8 / P5 | "choose bounded/unbounded and termination sensitivity before proof" | "For the first model (AX-MDL-0001) the P5 claim is termination-insensitive nonleakage under a public static schedule, following seL4's nonleakage; O8 is recorded only inside the bounded scheduling model." | Resolves an open choice; sets the model bound; P5 wording unchanged |
| SR-06 | THREAT_MODEL, A09 | A09 assumes a trusted review surface; adversary "can control one eligible person's credential" | Add: "A09 is per-principal. Compromise of one approver's endpoint violates A09 for that principal only; P8 then holds for the uncompromised principal, and P2a's two-distinct-subject rule is what limits the damage." | P2, P8; makes the boundary of the compromised-credential case explicit |
| SR-07 | ASSUMPTION_REGISTER A02 | "distinct eligible maker/checker IDs represent distinct independently controlled persons only if the organizational identity authority attests this" | Add: "the attestation is a dated, auditable record naming the authority and its evidence; without that record P2b is not claimed." | P2b, G4 evidence |
| SR-08 | TCB_BUDGET | TCB01–TCB03 (parser, certificate checker, deny evaluator, canonical decoder) capped at 800 lines | "Review whether TCB01 belongs in the verifier budget: either move it to the 2,500-line enforcement budget or raise the verifier ceiling to 1,200 before G3. Do not compress code to meet a number." | G3 evidence; budget feasibility |
| SR-09 | PROPERTIES P6 | "exactly associated atomic durable attributable event (unique effect ID …)" | Add: "associated means the event carries the effect ID of the consumed decision record D and the envelope digest; an audit append with no matching effect ID, or an effect with no audit event, falsifies P6." | P6, S10 |
| SR-10 | POLICY_LOGIC | "Distinct(a,b) is a trusted inequality predicate over canonical subject IDs, not public keys" | Add: "Distinct is supplied only from the trusted enrolment snapshot (A02) and is never derived from request fields; a request asserting distinctness is ignored." | P2a, P-SOUND |

## 3. Why these ten

They are the places where a frozen statement depends on a fact that is currently only named in prose. SR-01 is the clearest: A01 says credential lifecycle matters and P4 never consumes it. SR-02 and SR-09 make two words ("consumed", "associated") into objects a checker can quantify over. SR-03 gives P8's counterexample a formal target. SR-05 closes a choice P5 explicitly leaves open. SR-06 and SR-07 stop two claims (P8 under a stolen credential, P2b) from being read more broadly than the assumptions allow. SR-04 is bookkeeping. SR-08 is a budget question that should be settled before an implementation exists. SR-10 closes a small hole: a request field named "distinct" must not be able to satisfy the predicate.

## 4. Gaps recorded, no delta proposed

- **Termination and timing.** Out of the model by A10; if a deployment leaks timing, P5 does not cover it. Recorded, not fixed.
- **Refinement.** No delta can create a proof of implementation; G3 must label the result implementation-tested until a refinement exists.
- **Human comprehension.** Outside A09 and P8 by design; the ESORICS 2019 study shows why.
- **Availability.** Denial of service is excluded; A11 only bounds runs.
- **Host compromise.** A03 and A10 exclude a privileged substrate attacker; the model is about the boundary, not the machine.
- **Unknown routes.** S01–S14 are proposed; no implementation exists to enumerate adapters against. Unknown route = not covered, as the matrix says.

## 5. Owners needed before any delta is accepted

A formal model author (to say whether SR-02 and SR-09 are expressible in the chosen logic), an independent specification reviewer, and the research sponsor for the decision. No name is assigned; the sign-off fields in RESEARCH_GATES.md stay blank until a person fills them.

## 6. What acceptance would require

Accepting any item creates a **new** revision, not an edit: a new model revision (AX-MDL-0001 or later) per MODEL_REGISTRY.md with its own manifest and hashes, a new governance revision if a governance file changes, and re-run of dependent obligations. AX-MDL-0000, AX-GOV-0001 and AX-REL-0004 stay intact. Rejected items stay recorded with the reason.

## 7. Assessment of the frozen catalogue (no change requested)

Consistency checks run on 2026-12-27 against the shipped files: A01–A12 are all defined and all referenced; the assumption sets in PROPERTIES.md match claim register rows C03–C12; P-SOUND is C12; T01–T20 are all defined and all referenced; S01–S14 are all marked proposed; TCB01–TCB11 exist and the 800 / 2,500 ceilings are internally consistent; the nine AX-MDL-0000 hashes and the manifest hash recompute. No contradiction was found between PROPERTIES.md, OBSERVATIONS.md, THREAT_MODEL.md and POLICY_LOGIC.md.

Three statements are stronger than they first look. P0 is written over an independently defined effect relation E, not over transition names, so it cannot be satisfied by renaming; T15 gives it a real bypass attempt. P8 binds the reviewed view, the challenge, the digest and the executed envelope, which is more than the WYSIWYS guidance in the literature usually states. P7 forbids the trivial "deny everything" system, and P1's counterexample list (stale rule, mismatched effect, forged leaf) is a usable test plan.

Two statements are the weakest, and no delta is proposed because the weakness is inherent. P5 is only as strong as O1–O8: every omitted channel (timing, cache, power, host metadata) is outside the theorem, and the document says so. P7 proves existence of a lawful path, not availability: a system that denies under load satisfies P7. Both are recorded as limits rather than defects.

One wording point is left as a question, not a delta: P1 says Valid(r, Sigma) "at commit" while P0 says the decision is "verified at the effect's linearization point". If the two points can differ in the model, the proof must say which one P1 refers to. SR-02's decision record would settle it; if the sponsor prefers not to accept SR-02, Phase 2 should state the linearization point once, in PROPERTIES.md, and use the same phrase in P0 and P1.
