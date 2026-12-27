# Phase 2 research plan (proposed)

Deliverable 5 of 6. Date: 2026-12-27. Planning only: no implementation, no proof run, no gate approval. Phase 2 starts only after G0 and G1 are signed by the sponsor and a named reviewer (RESEARCH_GATES.md).

## 1. Shape of Phase 2

Two tracks in one workspace: a **formal track** (Lean 4 model of the D01 policy and the state machine; TLA+ model of concurrency and recovery) and a **prototype track** (a small Python reference monitor for the synthetic demonstrator), started only after G1. Every artefact is additive; nothing in the frozen baseline is edited. Any accepted SPEC_REVIEW delta creates a new revision before work begins.

## 2. Milestones

| # | Weeks | Work | Exit criterion | Gate |
|---|---|---|---|---|
| M1 | 1 | Allocate **AX-MDL-0001** (see §5); write the Lean encoding of the D01 fragment: types, facts, rules, least-fixed-point evaluation, the certificate checker | Files hashed; a Lean file with the semantics compiles; no theorem claimed | G1 start |
| M2 | 2–3 | Prove **P-SOUND** (checker accepts ⇒ Permit in LFP) on the smallest model; record the axiom audit and the proof size | Proof term checked; no `sorry`; `#print axioms` recorded | G2 candidate |
| M3 | 3–4 | Lean model of the abstract state machine: state, initial condition, transitions T01–T20, the effect relation E defined independently of transition names; state **P0** | Model compiles; P0 stated; T15 present as a transition | G1 sign-off |
| M4 | 4–6 | Prove **P1** and **P2a** from P-SOUND; prove **P0** over all transition constructors; write **P8** as a relation between Review, Confirm, Sign and Execute | Machine-checked theorems or recorded failure | G2 |
| M5 | 5–7 | TLA+ model of concurrency: **P3** (unique release under retry and crash), **P4** (revocation and policy-update races), T12 (recovery); run TLC at stated bounds | TLC output with bounds; counterexample trace if found | G2 (bounded) |
| M6 | 6–8 | Mutation controls **M-P0-01** and **M-P0-02**; the **P7** positive path; negative tests for P2 and P8 | Mutants produce the expected violation; baseline does not; P7 witness reachable | G2 |
| M7 | 8–10 | **P6** audit model and **P5** observation model (termination-insensitive nonleakage, per SR-05 if accepted) | Machine-checked or bounded result, or a recorded negative | G2 |
| M8 | 10–12 | Prototype: Python reference monitor, differential tests against the Lean model, TCB line count against the budget, evidence manifests | Test report; TCB count; G3 readiness note | G3 pre-check |

Weeks are indicative; each milestone is gated on the previous one, not on the calendar.

## 3. Theorem dependency order

P-SOUND → P1 (authorisation soundness) → P0 (complete mediation, uses the decision record) and P3 (replay, in TLA+); P2a depends on P1 and P8; P4 depends on P1 and the state machine; P6 and P5 are independent and can be attempted in parallel; P7 needs one lawful trace and the negative controls. P0 must be proved before any other property is claimed as a deployment statement: without complete mediation the rest describe a monitor that could be bypassed.

## 4. Effect inventory, bypass and positive path

The model's effect relation E is enumerated from state deltas, resource-access events and emissions, never from transition labels. T15 (direct synthetic adapter invocation without a decision record) is a first-class transition. **M-P0-01** removes only T15's guard and must produce a trace where a protected effect occurs with no decision; **M-P0-02** renames the effect-producing transition (or adds an equivalent recovery route) and P0 must still flag it. A mutant that still passes means the effect relation is wrong or the mutation is unreachable: mark the falsification attempt failed and fix the model, never P0. The P7 positive control is a well-formed request, two distinct enrolled subjects, trusted review and confirmation, a valid derivation and a current snapshot, ending in one committed release and one audit event.

## 5. Model revision allocation (procedure)

1. Freeze the inputs: list every file a check depends on and compute SHA-256 per file.
2. Write the manifest JSON with id `AX-MDL-0001`, parent `AX-MDL-0000`, status `allocated`, toolchain pins, bounds and coverage; compute the canonical manifest hash (sorted keys, compact separators).
3. Record the entry in MODEL_REGISTRY.md only through an approved successor (the registry is frozen in v0.4).
4. Mutants get `AX-MDL-0001-M01`, `M02`, derived from the named baseline with the exact one-guard diff and all unchanged hashes.
5. A check's header cites the revision, the property, the assumptions and the command; a result against a spec-only or reserved ID is not admissible.

## 6. Commands and manifests (to be established, not invented)

`lean` / `lake build` with the pinned toolchain and `lean-toolchain` file; `lake env lean` for the axiom audit; `java -jar tla2tools.jar` (TLC) with the model configuration; `python3` with a pinned interpreter for the differential tests. Each gets a PROOF_HEADER_TEMPLATE.md entry: run ID, UTC date, exact command, cwd, exit code, output hashes, bounds, explored states. No command or version is recorded as fact until it has been run and its hash is in the manifest.

## 7. Gate plan and roles

- **G0** (Phase 1 exit): this handoff. Sponsor and a domain/security reviewer read the six documents, decide on SR-01–SR-10, and sign or record objections.
- **G1** (spec and model): formal model author confirms the T01–T20 and S01–S14 inventories against the Lean/TLA+ model; independent spec reviewer checks that the model does not weaken P0–P8; sponsor signs.
- **G2** (evidence): independent proof reviewer reruns the checker from the pinned inputs; sponsor signs each claim separately, not the gate as a whole.
- **G3/G4**: after M8, and only with an independent reviewer who did not write the proof.

Roles are unassigned. The sign-off record in RESEARCH_GATES.md stays blank until a named person writes in it.

## 8. Stop conditions

Stop and report if: a mutation produces no counterexample and the cause is not found; a proof requires weakening a property statement; the TCB exceeds its budget without an approved ADR; a tool pin cannot be reproduced; or the 12-week schedule ends without P-SOUND, P0 or P1 machine-checked. Each is a result to record, not a reason to relax the claim.
