/-
AXIOM — model revision AX-MDL-0003 (v0.7)
State machine for the release boundary: P0 (complete mediation) and
P1 (authorization soundness).

Builds on Axiom/Policy.lean (AX-MDL-0001, unchanged): the same D01 fragment,
the same `Derives` least fixed point.

Scope: an abstract state machine with the transitions of the v0.6 monitor
(propose, approve, validate, commit, bypass, revoke).  The effect relation
`Effect` is defined from the state delta (the ledger list), not from a
transition name.  P0 says: any step that changes the ledger consumed a
monitor-issued decision, and the ledger only grows by exactly one entry.
P1 says: any commit step that changes the ledger was preceded by a valid
policy check in that state.

Out of scope: the certificate checker (see Policy.lean), TLA+ concurrency
(see proofs/tla), cryptographic assumptions, refinement of the Python code.
-/

import Axiom.Policy

namespace AXIOM.State

open AXIOM.Policy

/-- An approval: a subject with a role that signed an envelope digest. -/
structure Approval where
  subject : Nat
  role : Nat            -- 0 = maker, 1 = checker
  envDigest : Nat
  deriving DecidableEq, Repr

/-- A decision record: monitor-issued, single-use. -/
structure Decision where
  id : Nat
  envDigest : Nat
  requestId : Nat
  status : Nat          -- 0 = issued, 1 = consumed
  deriving DecidableEq, Repr

/-- The canonical release envelope (fields that matter for the policy). -/
structure Env where
  requestId : Nat
  digest : Nat
  policyVersion : Nat
  stateVersion : Nat
  expiry : Nat
  amount : Nat
  beneficiary : Nat
  deriving DecidableEq, Repr

/-- Machine state. -/
structure State where
  ledger : List Nat          -- request ids released (the protected effect)
  ledgerDec : List Nat       -- decision id used for each release
  consumed : List Nat        -- request ids already released
  decisions : List Decision
  approvals : List Approval
  policyVersion : Nat
  stateVersion : Nat
  clock : Nat
  deriving Repr

/-- Trusted policy configuration. -/
def limitMinor : Nat := 50000
def blockedBeneficiaries : List Nat := [666]

/-- Facts are built from trusted state and the envelope, never from a
    caller-supplied assertion (A05, POLICY_LOGIC). -/
def facts (s : State) (env : Env) : List GAtom :=
  let rid := env.requestId
  let apprs := s.approvals.filter (fun a => a.envDigest = env.digest)
  let subs := apprs.map (fun a => a.subject)
  [("release", [rid])]
    ++ (apprs.filter (fun a => a.role = 0)).map (fun a => ("maker", [a.subject, rid]))
    ++ (apprs.filter (fun a => a.role = 1)).map (fun a => ("checker", [a.subject, rid]))
    ++ apprs.map (fun a => ("active", [a.subject]))
    ++ (subs.flatMap (fun m =>
          (subs.filter (fun c => decide (c ≠ m))).map (fun c => ("distinct", [m, c]))))
    ++ (if env.policyVersion = s.policyVersion then [("current_policy", [rid, env.policyVersion])] else [])
    ++ (if env.stateVersion = s.stateVersion then [("current_state", [rid, env.stateVersion])] else [])
    ++ (if env.requestId ∈ s.consumed then [] else [("unused", [rid])])
    ++ (if s.clock ≤ env.expiry then [("fresh", [rid])] else [])
    ++ (if env.amount > limitMinor then [("over_limit", [rid])] else [])
    ++ (if env.beneficiary ∈ blockedBeneficiaries then [("blocked_recipient", [rid])] else [])

/-- The D01 rules, same shape as POLICY_LOGIC.md and the Python monitor. -/
def rules : List Rule :=
  [ { head := ⟨"permit", [Term.var 0]⟩,
      body := [ ⟨"release", [Term.var 0]⟩,
                ⟨"maker", [Term.var 1, Term.var 0]⟩,
                ⟨"checker", [Term.var 2, Term.var 0]⟩,
                ⟨"distinct", [Term.var 1, Term.var 2]⟩,
                ⟨"active", [Term.var 1]⟩,
                ⟨"active", [Term.var 2]⟩,
                ⟨"fresh", [Term.var 0]⟩,
                ⟨"unused", [Term.var 0]⟩,
                ⟨"current_policy", [Term.var 0, Term.var 3]⟩,
                ⟨"current_state", [Term.var 0, Term.var 4]⟩ ] },
    { head := ⟨"forbid", [Term.var 0]⟩, body := [ ⟨"blocked_recipient", [Term.var 0]⟩ ] },
    { head := ⟨"forbid", [Term.var 0]⟩, body := [ ⟨"over_limit", [Term.var 0]⟩ ] } ]

def snapshot (s : State) (env : Env) : Snapshot :=
  { facts := facts s env, rules := rules }

/-- Valid: Permit(r) is derivable from the snapshot and Forbid(r) is not. -/
def Valid (s : State) (env : Env) : Prop :=
  Derives (snapshot s env) ("permit", [env.requestId]) ∧
    ¬ Derives (snapshot s env) ("forbid", [env.requestId])

/-- The independent effect relation: the ledger changed. -/
def Effect (s s' : State) : Prop := s'.ledger ≠ s.ledger

/-- Transitions.  `bypass` is an adversarial attempt and is a stuttering
    step: the guard denies it, so the state does not change. -/
inductive Action where
  | propose (env : Env)
  | approve (a : Approval)
  | validate (env : Env) (decId : Nat)
  | commit (env : Env) (decId : Nat)
  | bypass (env : Env)
  | revoke

def consume (decs : List Decision) (decId : Nat) : List Decision :=
  decs.map (fun x => if x.id = decId then { x with status := 1 } else x)

inductive Step : State → Action → State → Prop where
  | propose (s : State) (env : Env) : Step s (.propose env) s
  | approve (s : State) (a : Approval) :
      Step s (.approve a) { s with approvals := a :: s.approvals }
  | validate (s : State) (env : Env) (decId : Nat) (h : Valid s env) :
      Step s (.validate env decId)
        { s with decisions := ⟨decId, env.digest, env.requestId, 0⟩ :: s.decisions }
  | commit (s : State) (env : Env) (decId : Nat) (d : Decision)
      (hmem : d ∈ s.decisions) (hid : d.id = decId) (hstat : d.status = 0)
      (hdig : d.envDigest = env.digest) (hunused : env.requestId ∉ s.consumed)
      (hval : Valid s env) :
      Step s (.commit env decId)
        { s with ledger := s.ledger ++ [env.requestId],
                 ledgerDec := s.ledgerDec ++ [decId],
                 consumed := env.requestId :: s.consumed,
                 decisions := consume s.decisions decId,
                 stateVersion := s.stateVersion + 1 }
  | bypass (s : State) (env : Env) : Step s (.bypass env) s
  | revoke (s : State) : Step s .revoke { s with policyVersion := s.policyVersion + 1 }

def DecisionIssued (s : State) (decId : Nat) : Prop :=
  ∃ d ∈ s.decisions, d.id = decId ∧ d.status = 0

def DecisionConsumed (s : State) (decId : Nat) : Prop :=
  ∃ d ∈ s.decisions, d.id = decId ∧ d.status = 1

theorem consumed_mem (decs : List Decision) (decId : Nat) (d : Decision)
    (hmem : d ∈ decs) (hid : d.id = decId) :
    { d with status := 1 } ∈ consume decs decId := by
  unfold consume
  exact List.mem_map.mpr ⟨d, hmem, by simp [hid]⟩

/-- **P0 — complete mediation.**  Every step that changes the ledger consumed
    a decision that was issued in the state before the step; the ledger grows
    by exactly one entry and the decision id is recorded with it. -/
theorem P0_complete_mediation (s s' : State) (a : Action) (h : Step s a s')
    (heff : Effect s s') :
    ∃ decId r, DecisionIssued s decId ∧ DecisionConsumed s' decId ∧
      s'.ledger = s.ledger ++ [r] ∧ s'.ledgerDec = s.ledgerDec ++ [decId] := by
  cases h with
  | propose env => exact absurd rfl heff
  | approve a => exact absurd rfl heff
  | validate env decId h => exact absurd rfl heff
  | bypass env => exact absurd rfl heff
  | revoke => exact absurd rfl heff
  | commit env decId d hmem hid hstat hdig hunused hval =>
      refine ⟨decId, env.requestId, ⟨d, hmem, hid, hstat⟩, ?_, rfl, rfl⟩
      exact ⟨{ d with status := 1 }, consumed_mem s.decisions decId d hmem hid, by simp [hid], rfl⟩

/-- **P1 — authorization soundness.**  Any commit step that changes the ledger
    was preceded, in that same state, by a valid policy check: Permit(r) is
    derivable from the trusted facts and no Forbid(r) is derivable. -/
theorem P1_authorization_soundness (s s' : State) (env : Env) (decId : Nat)
    (h : Step s (.commit env decId) s') (heff : Effect s s') :
    Valid s env := by
  cases h with
  | commit env decId d hmem hid hstat hdig hunused hval => exact hval

/-- A step that is not a commit cannot change the ledger. -/
theorem no_effect_without_commit (s s' : State) (a : Action) (h : Step s a s')
    (heff : Effect s s') : ∃ env decId, a = .commit env decId := by
  cases h with
  | propose env => exact absurd rfl heff
  | approve a => exact absurd rfl heff
  | validate env decId h => exact absurd rfl heff
  | bypass env => exact absurd rfl heff
  | revoke => exact absurd rfl heff
  | commit env decId d hmem hid hstat hdig hunused hval => exact ⟨env, decId, rfl⟩

/-- A blocked recipient can never be Valid: the forbid rule fires from the
    trusted configuration fact. -/
theorem blocked_recipient_not_valid (s : State) (env : Env)
    (hb : env.beneficiary ∈ blockedBeneficiaries) : ¬ Valid s env := by
  intro hv
  apply hv.2
  have hmem : ("blocked_recipient", [env.requestId]) ∈ facts s env := by
    simp only [facts]
    simp [hb]
  have hrule : ({ head := ⟨"forbid", [Term.var 0]⟩,
                  body := [ ⟨"blocked_recipient", [Term.var 0]⟩ ] } : Rule) ∈ rules := by
    simp only [rules, List.mem_cons]
    simp
  exact Derives.rule (S := snapshot s env) hrule (fun _ => env.requestId)
    (fun b hb' => by
      rcases List.mem_singleton.mp hb' with rfl
      exact Derives.fact hmem)

#print axioms P0_complete_mediation
#print axioms P1_authorization_soundness
#print axioms no_effect_without_commit
#print axioms blocked_recipient_not_valid

end AXIOM.State
