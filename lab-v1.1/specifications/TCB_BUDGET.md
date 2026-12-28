# Trusted computing base register and size budget (A06 elaboration, v0.3)
Design budget only; no implementation or code-size measurement exists. This scaffold does not amend A06 or pretend assumptions are established.

| TCB ID | Trusted component | Role / scope | Evidence or residual assumption |
|---|---|---|---|
| TCB01 | Canonical typed decoder/envelope and binding adapter | Strict parser, canonical form, typed effect and snapshot identity | A05; parse/render/refinement tests |
| TCB02 | Proof checker | Bounded certificate decoder, trusted fact/rule resolution, inference-DAG checking | A06; P-SOUND, negative/incomplete/oversize checks |
| TCB03 | Independent policy evaluator | Finite closure and forbid/uncertainty rejection; not requester-supplied absence proof | A04,A06; semantics and evaluator equivalence |
| TCB04 | Enforcement monitor/dispatcher | Fixed guards, decision creation, effect-scoped consume, complete mediation | A03–A08; P0/P1 and adapter inventory |
| TCB05 | State and audit transaction adapter | Atomic commit, unique-ID state, expiry/revocation, recovery | A07,A08; concurrency/recovery refinement |
| TCB06 | Trusted review/confirm/signing bridge | Render canonical envelope, challenge/version binding, signer invocation | A01,A05,A09; P8 tests and residual UI trust |
| TCB07 | Identity enrolment and policy provisioning adapters | Canonical unique subject mapping and scoped, authentic policy facts | A02,A04; identity-authority evidence, no claim of human independence from keys |
| TCB08 | Cryptographic dependencies/key trust anchors | Signature/digest/entropy/credential verification and protected keys | A01,A12; standards, pinned dependencies, named assumptions |
| TCB09 | Formal tool trust base | Proof checker kernel; compiler/runtime if used to generate or execute verified code | A06; exact executable/dependency hashes and assumption/axiom audit |
| TCB10 | Deployment substrate | DB atomicity, OS/kernel, filesystem, network sandbox, platform, clock/storage/checkpoint | A03,A07,A08,A10; explicit isolation/linearization/measurement evidence |
| TCB11 | Output serializer, observation/label checks and sink adapters | Prevent undeclared release to low observers, scope logs and exports | A03,A05,A10; P0/P5 inventory and conformance |

Untrusted: LLM/proof proposer, user/agent clients, request network, generated explanations, untrusted retrieved content and draft proof bundles. Their compromise alone must not imply monitor authority.

## Proposed ceilings for initial reference implementation
- Custom verifier subsystem TCB01–TCB03 combined: **800 nonblank, noncomment source lines**, including parser, certificate checker and independent deny evaluator. Do not count documentation/test fixtures as runtime code. Include any generated source in separately reported generated LOC; generated runtime logic counts toward the budget, not an escape hatch.
- All AXIOM-authored enforcement TCB code TCB01–TCB07 and TCB11 combined: **2,500 nonblank, noncomment lines** (shared files counted once). Budget is an architectural target, not proof of security. Synthetic demonstrator excludes production integration.
- External libraries, language runtime, OS/kernel, trusted hardware, cryptography and proof-assistant kernel are **not** counted in custom LOC ceiling; they remain in total trust inventory and must be individually pinned/hashed with dependency/SBOM and trust assumptions. Report source/compiled size when obtainable; do not imply they are tiny or verified.
- Evaluate total reachable trusted code paths, dependency graph and unsafe/trusted interfaces. No hiding trusted behavior in libraries, generated code, remote service calls, scripts or omitted adapters.
- Before claiming G3, record exact pinned counting tool/version and command, files/subsystems counted, per-file counts, generated counts, extraction scope and hash. If over budget, stop and propose ADR with reason, alternative and impact; owner approves any changed cap before claim. If feasible, prefer fewer trusted modules and stronger formal coverage over artificially compressed code.
