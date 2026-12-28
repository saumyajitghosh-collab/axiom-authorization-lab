# Phase 1 formal-methods decision — proposed toolchain

Deliverable 4 of 6. Date: 2026-12-27. Recommendation for Phase 2; no tool is pinned and no run was made. Version numbers below were observed on 2026-12-27 and are recorded as observations, not as pins.

## 1. The question

Which is the smallest toolchain that can (a) state and machine-check the policy soundness obligation P-SOUND and the authorisation invariants P1, P2, P8, (b) find counterexamples for the concurrent obligations P3, P4 and the recovery path T12, and (c) leave an honest record of what was proved about a model versus what was tested about code — inside the TCB budget of TCB_BUDGET.md and a single-researcher schedule?

## 2. Recommendation

1. **Lean 4** for the logical kernel: the D01 policy fragment, its least-fixed-point semantics, the certificate checker, P-SOUND, and the abstract state machine with P0, P1, P2, P6, P8. One language, one kernel, one set of definitions to reason about; proofs are terms checked by a small kernel, and `#print axioms` gives the axiom audit the evidence protocol asks for.
2. **TLA+ with TLC** for the concurrent and failure behaviour: P3 (replay, retry, crash), P4 (revocation and policy-update races), T12 (recovery). TLC is a bounded explicit-state checker: it finds counterexamples quickly and proves nothing beyond the stated bounds, which is exactly the evidence tier the claim register labels *bounded-model-checked*.
3. **A small Python reference monitor** for the demonstrator, developed only after G1, with differential random tests against the Lean model (the Cedar precedent) and property tests. Result label: *implementation-tested*, never *implementation-refined*.

## 3. Options considered

| Tool | Good for | Cost and trust base | Verdict |
|---|---|---|---|
| **Lean 4** | Dependent-type proofs; executable model; small kernel; `#print axioms`; existing Cedar formalisation as a template | Steep learning curve; kernel, toolchain and (for `native_decide`) the compiler sit in the TCB | **Chosen** for the logical kernel |
| **Coq / Rocq** | Mature proof assistant; extraction | Comparable cost; no advantage here over Lean | Second choice |
| **Isabelle/HOL** | Strong automation; large libraries | Less natural for executable-model differential testing | Alternative |
| **F\*** | SMT-backed proofs; extraction to OCaml/F# | Smaller ecosystem for this use | Not chosen |
| **Dafny** | Verifying imperative code directly | Better for code than for meta-theory (checker soundness) | Not chosen |
| **TLA+ / TLC** | Temporal specs, concurrency, counterexample traces; standard for distributed protocols | Bounded; TLC is a Java program; TLAPS proofs are heavy | **Chosen** for P3, P4, T12 |
| **Alloy** | Relational modelling, small scopes | Bounded and relational only | Not chosen |
| **SPIN** | Concurrency model checking in Promela | No gain over TLC for this spec | Not chosen |
| **Tamarin / ProVerif** | Symbolic protocol proofs for challenge, signature, replay | Different model (Dolev–Yao); not policy invariants | Optional later for the P8 exchange only |
| **Property-based testing alone** | Finding bugs fast | No proof | Supplementary only |

## 4. Policy logic

D01's provisional fragment (finite, typed, function-free, nonrecursive positive Datalog with independently evaluated forbids) is accepted for the first model. It is small enough to formalise in Lean in a few hundred lines, and the proof obligations are the right ones: **P-SOUND** (if the checker accepts, Permit(r) is in the least fixed point) by induction over the certificate DAG, and optionally **P-COMP** (completeness) only if a size bound is established. A proof that the checker is sound is worth more than a rich language; expressiveness can grow in a later revision.

## 5. What is in the trusted base

Every tool adds to TCB09 (formal tool trust base) and TCB10 (deployment substrate). To be recorded in the manifest before any run: the Lean version and toolchain file, the kernel's axioms used by the theorem, whether `native_decide` appears (it trusts the compiler — declare it or avoid it), the TLC/tla2tools.jar hash, the Java runtime version, and the Python version and hashes for the monitor. A proof that a theorem holds in Lean says nothing about the Python monitor; only a refinement or the differential test does.

## 6. Pinning and evidence protocol (proposal)

- Pin in a `lean-toolchain` file with an exact version, and commit `lake-manifest.json`; record the SHA-256 of every input file in the model manifest per MODEL_REGISTRY.md.
- Record the TLA+ tools release tag and the SHA-256 of `tla2tools.jar`, plus the Java version and the TLC constants and bounds used.
- Each proof or check gets a header per PROOF_HEADER_TEMPLATE.md, a run ID, UTC date, exact command and cwd, exit code and output hashes; keep the counterexample trace for every failure.
- Observed on 2026-12-27 and **not pinned**: Lean 4.37.1 (released 2026-12-17; 4.38.0-rc2 is a pre-release and should not be pinned); TLA+ tools 1.8.0 "Clarke" (released 2026-12-16); the Eclipse Toolbox is unmaintained, so use the command line or the VS Code extension.
- Pins are set when AX-MDL-0001 is allocated, not before; a pin recorded in a document is not a pin until the hash is in the manifest.

## 7. Model-to-implementation conformance

Phase 2 does not attempt a refinement proof. The plan is: (i) make the Lean model executable; (ii) generate random requests, policies and snapshots (including malformed ones) in the style of Cedar's fuzzing; (iii) compare the monitor's decision and the emitted effect record with the Lean model on the same input; (iv) keep every disagreement as a bug report, not a tweak to the model. The result is labelled implementation-tested. A refinement claim needs a proof that the Python code is a refinement of the Lean model, which is out of scope for Phase 2 and would need its own gate.

## 8. Risks

- **Schedule.** A Lean proof of P-SOUND and the state machine in ten weeks is optimistic; the first deliverable should be the smallest interesting theorem (P-SOUND on a one-tenant, one-action model), then extend.
- **Tool churn.** Lean releases often; pin one version and do not upgrade mid-run.
- **Spec fitted to the tool.** The formalisation must not weaken P0–P8 to make proofs easier; any change goes through SPEC_REVIEW.md and a new revision.
- **Trust-base creep.** `native_decide`, generated code, and a growing checker all enlarge TCB09; the 800-line verifier budget is the guard, and SR-08 asks whether it is realistic.
