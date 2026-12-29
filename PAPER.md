# AXIOM — a machine-checked authorization boundary for AI-proposed actions

**Project description and results summary.** Written 2026-12-29. This is not a
peer-reviewed paper and makes no security claim. It describes the research as
it stands in this repository: what is modelled, what is proved, what is only
tested, and what is not done.

---

## 1. The question

An AI agent can be asked to act: propose a payment, change a record, send data.
The agent reads text it did not write (an email, a document, a web page), and
it can be wrong or manipulated. So the question is not "will the agent behave?"
but:

> Can a small, deterministic boundary be built so that *no protected effect
> happens without a valid, current, effect-bound authorization witness*, and can
> that statement be **machine-checked** rather than argued?

AXIOM is an attempt to answer that for one concrete case: an agent proposes a
payment; two people must approve it; a rule checker decides; the ledger only
changes with a valid witness.

## 2. The boundary in one picture

```
  untrusted agent  ──propose──►  envelope (exact canonical fields)
                                      │
      maker ──review──► confirm ──► sign ──┐
   checker ──review──► confirm ──► sign ──┤
                                      ▼
                     policy checker (small, independent)
                     permit proof ✓   forbid ✗
                                      ▼
                        monitor decision record (single use)
                                      ▼
                             ledger  +  audit
```

The agent has **no authority**. It can only write a proposal. Everything that
moves money is done by the monitor, which requires:

1. two distinct enrolled subjects (maker and checker), each active in the
   required role, who reviewed, confirmed and signed the **same** canonical
   envelope (same rendered view);
2. a certificate for `permit(r)` accepted by the checker, and no `forbid`
   rule applicable (blocked recipient, over the limit);
3. current policy/state/identity versions and an unused request id;
4. one monitor-issued decision record, consumed exactly once.

## 3. Threat model and assumptions

Adversary: an arbitrarily adaptive AI-generated request; knows all public code,
semantics and **public** keys; can send malformed, replayed, stale, reordered
or delayed inputs; can influence AI summaries; controls one eligible person's
credential (not both). Private signing keys remain protected except for that
one compromised credential. It can attempt any transition an ordinary caller
can, including direct resource sinks, admin interfaces, retries and recovery.

Trust assumptions A01–A12 are numbered in `lab/specifications/ASSUMPTION_REGISTER.md`.
The important ones: signature unforgeability (A01, conditional on named
schemes), independent identity authority (A02), honest trusted review surface
(A09), atomic check-and-write (A07), and information-theoretic limits (A12).
None of the assumptions is proved here; each carries its failure consequence.

## 4. The properties

The catalogue is in `lab/specifications/PROPERTIES.md` (P0–P8, plus P-SOUND).
Short form:

| Id | Property | Status in the v1.1 Lean model |
|---|---|---|
| P-SOUND | an accepted policy certificate only contains derivable atoms | **proved** (`check_sound`, since v0.5) |
| P0 | complete mediation: every ledger effect consumed a decision issued before it, and the entry payload matches that decision's envelope | **proved** (`P0_complete_mediation`) |
| P1 | authorization soundness: a commit that changes the ledger implies `Valid` (permit derivable, no forbid) | **proved from the checker** (`P1_authorization_soundness`, via `check_sound` + `forbidCheck_sound`) |
| P2a | two distinct subjects, same envelope, maker + checker, role-matched active eligibility, current identity version | **proved** (`P2a_separation_of_duties`) |
| P2b | those subjects are distinct humans | **assumed** (A02) — not a mathematical claim |
| P3 | at most one release per request id | **bounded model-checked** (TLC, AX-MDL-0003; recovery/retry in AX-MDL-0008) |
| P4 | revocation/freshness at commit | **bounded model-checked** (TLC, AX-MDL-0003) and partly in Lean (`deactivate_makes_stale`) |
| P5 | tenant isolation (noninterference) | **not proved** — observation set O1–O8 defined |
| P6 | audit integrity | **not proved** |
| P7 | non-vacuity: a lawful release is reachable from `InitState` | **proved** (`P7_lawful_release`, a concrete trace) |
| P8 | review-to-sign binding, unique single-use challenges | **proved** (`P8_review_binding`: challenge uniqueness, review binding, single use) |
| — | decision ids pairwise distinct; admin effects carry an actor-bound admin witness | **proved** (`decision_ids_unique`, `admin_effect_witness`) |

## 5. The formal model

Lean 4 (`proofs/lean/Axiom/Policy.lean`, `StateMachine.lean`), Lean 4.37.1,
no Mathlib. Two layers:

**Policy layer.** A finite, typed, function-free, nonrecursive positive Datalog
fragment (decision D01) with an independent forbid rule. A snapshot is facts +
rules; `Derives` is its least fixed point; a certificate is a list of
derivation steps in topological order; `check` accepts only if every step
follows. `check_sound` (P-SOUND) is the bridge from the executable checker to
the logical semantics. `forbidCheck` is an executable check with its own
soundness theorem (`forbidCheck_sound`).

**State machine.** Typed envelopes, enrolments, reviews, approvals, decisions,
ledger entries. Transitions: `enrol`, `deactivate`, `review`, `confirm`,
`sign`, `validate`, `commit`, `revoke`, `recover`, `bypass`. `InitState`
contains a named genesis administrator. `Reachable` is the reflexive-transitive
closure; invariants are proved by induction over reachable states.

**What the proofs say (v1.1, AX-MDL-0007).** Every theorem depends only on
`propext, Classical.choice, Quot.sound`; there is no `sorry`.

- `P0_complete_mediation` — every step that changes the ledger consumed a
  decision issued before it; the new ledger entry carries the decision id and
  the request id, amount and beneficiary of that decision's envelope.
- `P1_authorization_soundness` — a commit that changes the ledger implies
  `Valid`: `permit` is derivable (via the accepted certificate and
  `check_sound`) and no `forbid` is derivable (via `forbidCheck_sound`).
- `P2a_separation_of_duties` — two approvals for the same envelope, distinct
  subjects, roles 0 and 1, each currently eligible (active enrolment with the
  matching role) and at the current identity version.
- `P8_review_binding` — in every reachable state: challenges are unique;
  every approval is backed by a confirmed, used review record with the same
  challenge, subject, envelope and view; a used review has exactly one
  approval.
- `decision_ids_unique` — decision ids are pairwise distinct, so a commit
  consumes exactly one decision.
- `admin_effect_witness` — an admin effect (enrol, deactivate, revoke) was
  performed by an actor that is an active admin in the state before the step.
- `P7_lawful_release` — a concrete trace from `InitState`: genesis admin enrols
  maker 1 and checker 2, both review, confirm, sign the same envelope, the
  checker accepts the certificate, the commit adds the ledger entry.
- `deactivate_makes_stale` — a deactivation bumps the identity version and
  makes earlier approvals ineligible.

**Bounded model checking (TLA+).** `AxiomRelease.tla` (AX-MDL-0003) models
revocation and replay for P3 and P4: the guarded config passes (348 states,
171 distinct); two deliberate mutants (unused-check removed; re-check-at-commit
removed) fail as expected. `AxiomRecovery.tla` (AX-MDL-0008, v1.2) adds the
crash between durable writes, recovery and the concurrent retry: the guarded
config passes (861 states, 342 distinct) and three mutants fail P3 —
`crash_between_writes` (WriteLedger, Crash, Recover, WriteLedger),
`concurrent_retry` (two BeginCommit pass the check) and `replay_after_recovery`
(recovery forgets `consumed`). Tool recorded in the evidence manifests: TLC2
Version 2026.12.27.014309 (rev: 52a6ba2), tla2tools.jar sha256
`660e7b331afbf57249801377f8352d12d953c838bf94e1dedd6b4c42bc6766c8`.

## 6. How the model was built — the counterexample record

Each revision answered a review. The record is kept rather than hidden:

| Version | Revision | Change |
|---|---|---|
| v0.5 | AX-MDL-0001 | policy fragment, `check_sound` (P-SOUND) |
| v0.6 | AX-MDL-0002 | closed CR01–CR06 (forged decision, two decisions for one request, stale policy, review metadata, empty certificate, duplicate effect) |
| v0.7 | AX-MDL-0003 | Lean P0/P1, TLA+ P3/P4 |
| v0.8 | AX-MDL-0004 | closed CR07–CR10 (mutant isolation, one-to-one P0 check, enrolment `active`, input semantics) |
| v0.9 | AX-MDL-0005 | explicit transitions, P1 derived from the checker, P2a, P8, P7 witness |
| v1.0 | AX-MDL-0006 | unique single-use challenges, canonical envelope + rendered view, executable forbid check, full ledger payload, admin witness |
| v1.1 | AX-MDL-0007 | genesis admin + P7 from `InitState`, actor-bound admin witness, identity version, unique decision ids |
| v1.2 | AX-MDL-0008 | bounded TLA+ recovery model: crash between durable writes, recovery, concurrent retry (guarded passes, three mutants fail P3) |

The Python prototype (57 checks) carries the same controls with mutants that
remove one guard each and must fail.

## 7. Evidence and reproducibility

- Every revision has a manifest (`specifications/MODEL_REVISION_AX-MDL-000N.json`)
  with the SHA-256 of its inputs, and an evidence folder with the recorded run
  outputs (`experiments/evidence/`).
- Lean: `LEAN_PATH=. lean Axiom/StateMachine.lean` after compiling `Policy.lean`;
  the `#print axioms` output is in `lean_check.txt` for each revision.
- An independent model-compilation receipt (2026-12-29) for AX-MDL-0007 is
  stored in `lab-v1.1/experiments/evidence/AX-MDL-0007/independent_verification_2026-12-29.txt`.
- The public demonstrator (`docs/index.html`, GitHub Pages) is a **browser
  simulation**, not the v1.1 Lean model: it is a JavaScript re-implementation
  of the monitor logic of the v0.9 prototype (AX-MDL-0005), with ten attack
  tiles. It does not include the v1.1 additions (genesis admin, identity
  version, actor-bound admin witness). Its results illustrate the rules; the
  formal statement is the Lean theorem.

## 8. What is not proved (and what that means)

- **P5 tenant isolation** and **P6 audit integrity** are specified but not
  proved.
- **Refinement**: the Python prototype is tested, not proved to correspond to
  the Lean model. `REFINEMENT_MAP.md` lists the correspondence but is a table.
- **Deployment**: the Lean model is a model. No claim about a running system,
  the compiler, the hardware or the host.
- **Cryptography**: signature unforgeability is assumption A01, conditional on
  named schemes; the challenge is a `Nat` in the model (its unpredictability
  is a cryptographic assumption).
- **Humans**: two distinct identities is a theorem (P2a); two distinct *people*
  is A02.
- **Availability, timing channels, side channels** are outside the model.
- No research gate (`lab/decisions/RESEARCH_GATES.md`) is signed.

## 9. Related work

- Proof-carrying authentication (Appel & Felten 1999) and authorization
  (Bauer, Schneider & Felten 2001; Garg & Pfenning 2010) — the proof-carrying
  request and the small checker.
- Reference monitors and noninterference (Anderson 1972; Lampson 1973; Rushby
  1981; seL4 and its information-flow proof, Murray et al. 2013).
- Policy languages: Cedar (OOPSLA 2024), SecPAL, Zelkova.
- AI-agent security: prompt injection, CaMeL (2025), AgentDojo.
- The author's Gate Symphony (SSRN 7255542, 2026) — the prior-art baseline for
  "an agent proposes, a boundary disposes".
- Shannon 1949 for what information-theoretic secrecy can and cannot mean.

## 10. How to read the repository

| Where | What |
|---|---|
| `README.md` | the app, the demo, the evidence table |
| `docs/index.html` | the browser demonstrator and attack simulations |
| `lab/` | v0.5 research workspace: charter, threat model, properties, assumptions |
| `lab-v0.6/` … `lab-v1.1/` | each revision, frozen |
| `lab-v1.1/proofs/lean/` | the current Lean model and theorems |
| `lab-v0.7/proofs/tla/` | the TLA+ model and configs |
| `app/` | the Python reference-monitor prototype and CLI |
