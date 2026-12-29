# AXIOM — synthetic release demonstrator

A small, self-contained research repo: a maker–checker release monitor for
synthetic cash transfers, with a policy certificate checker, a web demo, and
the research workspace behind it.

**The idea in one line:** an AI-style agent can *propose* a transfer, but it
cannot *release* one. A release needs two distinct enrolled people to review
and sign the exact envelope, and a small deterministic monitor to accept a
policy proof. A direct attempt to write the ledger is denied.

> Research prototype. Synthetic data only. No real funds, no real credentials,
> no security claim. Nothing here has been through an independent review.

**Live demo v1.0 (static, runs in your browser, with nine attack simulations):** https://saumyajitghosh-collab.github.io/axiom-authorization-lab/

**The research in detail:** [PAPER.md](PAPER.md) — problem, model, properties, what is proved, what is not.

## Run it

```bash
cd app
python3 -m axiom_app demo              # scripted release walkthrough in the terminal
python3 -m axiom_app serve --port 8000 # web demo at http://127.0.0.1:8000
python3 -m unittest discover -s tests -v
```

`app/` needs only Python 3.12 and the standard library. Nothing to install.

### What the web demo shows

The page is a visual board: a coin moves down five gates (AI agent → 2
signatures → rules → paid once → ledger). Ten attack tiles each play the
attempt; the stamp and the gate come from the monitor's actual answer
(BLOCKED, or WENT THROUGH when the checker is switched off):
the AI pays alone; one signs twice; change after signing; blocked recipient;
over the limit; old approval; fake proof; replay; write to the ledger.

Then the manual flow:

1. **Propose** — a scripted proposer (no model is called) suggests a transfer.
2. **Maker reviews and signs** — the envelope is rendered exactly; the signature
   binds the reviewed view and the envelope.
3. **Checker reviews and signs** — a second, distinct subject.
4. **Commit release** — the monitor checks the policy certificate, consumes the
   decision once and writes one ledger row and one audit event.
5. **Try a bypass (T15)** — a direct call to the ledger adapter is denied.

Buttons also cover: commit without both approvals (denied), tamper after review
(denied), and a replay of a used request id (denied).

### CLI

```
python3 -m axiom_app demo --scenario honest|inflated|wrong_beneficiary|duplicate
python3 -m axiom_app serve [--port 8000] [--host 127.0.0.1]
python3 -m axiom_app check FILE.json     # check a policy certificate
python3 -m axiom_app --version
```

## The policy checker

`app/axiom_app/policy.py` is a small Datalog-style policy fragment: finite,
function-free, nonrecursive, positive rules, with an independent forbid rule.
A certificate is a list of steps in topological order; the checker accepts it
only if every step follows from the snapshot. The same fragment is modelled in
Lean 4 in `lab/proofs/lean/Axiom/Policy.lean`, where `check_sound` is
machine-checked (P-SOUND: an accepted certificate only contains derivable
atoms).

```bash
# with Lean 4.37.1 on PATH, from the repo root
lean lab/proofs/lean/Axiom/Policy.lean
```

## Repository layout

| Path | What it is |
|---|---|
| `app/axiom_app/` | the app: policy checker, monitor, scripted proposer, CLI, local server |
| `app/static/index.html` | the one-page web demo |
| `app/tests/` | 23 unit tests (monitor controls, CR01–CR06 regressions, demo flow, HTTP API) |
| `lab/` | the AXIOM v0.5 research workspace: charter, specifications, threat model, properties, Lean model, evidence |
| `lab-v0.6/` | successor v0.6 (AX-MDL-0002): hardened monitor closing review counterexamples CR01–CR06, 37 prototype checks, Gate Symphony prior-art addendum |
| `lab-v0.7/` | successor v0.7 (AX-MDL-0003): Lean proofs of P0 and P1, TLA+/TLC model for P3 and P4, claim-register addendum with Gate Symphony |
| `lab-v0.8/` | successor v0.8 (AX-MDL-0004): monitor hardened against review counterexamples CR07–CR10; 51 prototype checks |
| `lab-v0.9/` | successor v0.9 (AX-MDL-0005): explicit Lean execution model (P0, P1 from the checker, P2a, P8, P7 witness); v0.9 prototype, 57 checks; refinement map |
| `lab-v1.0/` | successor v1.0 (AX-MDL-0006): consolidated Lean model — unique single-use challenges, canonical envelope/view binding, executable forbid check, full ledger payload, admin witness |
| `lab-v1.1/` | successor v1.1 (AX-MDL-0007): genesis admin + P7 from InitState, actor-bound admin witness, identity-version eligibility, unique decision ids |
| `lab-v1.2/` | successor v1.2 (AX-MDL-0008): bounded TLA+ model for durable recovery and concurrent retry safety (crash between durable writes, recovery, retry) with three mutants |
| `lab/proofs/lean/Axiom/Policy.lean` | Lean model of the policy fragment and proof of P-SOUND |
| `lab/specifications/` | A01–A12 assumptions, P0–P8 properties, O1–O8 observations, transition and sink inventories |
| `lab/experiments/evidence/` | recorded run outputs and manifests |
| `lab/decisions/` | ADRs, the research gates, D01 |

Start with `lab/SUCCESSOR_v0.5.md` and `lab/README.md` for the research side.

## Status and limits — evidence by version

| Version | Revision | Lean, machine-checked (Lean 4.37.1) | TLC | Prototype checks |
|---|---|---|---|---|
| v0.5 | AX-MDL-0001 | `check_sound` (P-SOUND) | — | 21 |
| v0.6 | AX-MDL-0002 | — | — | 37 |
| v0.7 | AX-MDL-0003 | P0, P1 (with `Valid` assumed), no_effect_without_commit | P3/P4 guarded pass; two guard-removed configs fail | 37 |
| v0.8 | AX-MDL-0004 | — | — | 51 |
| v0.9 | AX-MDL-0005 | P0, P1 (from the checker), P2a, P8, P7 | — | 57 |
| v1.0 | AX-MDL-0006 | P0 (payload), P1 (forbidCheck), P2a (eligibility), P8 (unique challenge), admin_effect_witness | — | 57 (unchanged) |
| v1.1 | AX-MDL-0007 | all of v1.0 + decision_ids_unique, P7 (from InitState), admin actor binding, deactivate_makes_stale | — | 57 (unchanged) |
| v1.2 | AX-MDL-0008 | (Lean unchanged from v1.1) | recovery model: guarded passes (861 states); crash_between_writes, concurrent_retry, replay_after_recovery fail P3 | 57 (unchanged) |

- Every Lean result above depends only on `propext, Classical.choice,
  Quot.sound`, with no `sorry`.
- The live demo is the v1.3 static page (a browser simulation of the v0.9
  monitor logic — not the v1.1 Lean model; it has a "Break the checker" toggle
  to show an attack get through); the Python evidence is the v0.9 prototype
  (57 checks); the latest Lean evidence is v1.1 (`lab-v1.1/`).
- **Only tested, not proved:** the Python monitor is not proved to refine the
  Lean model; the TLA+ model is bounded (AX-MDL-0003).
- **Not done:** P5 tenant isolation, P6 audit integrity, a refinement proof,
  TLC for clock advancement (crashes and retries are bounded-checked in v1.2).
  No gate in `lab/decisions/RESEARCH_GATES.md` is signed.
- The "AI" in the demo is a scripted proposer; no language model is called.

## Licence

No licence has been chosen yet — see [LICENCE.md](LICENCE.md). Without a
licence, the code is public to read but not licensed for reuse. Adding one is a
single file; open an issue if you want to discuss it.
