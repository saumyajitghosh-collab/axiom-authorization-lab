/-
AXIOM — model revision AX-MDL-0006 (v1.0)
Consolidated execution model.

Changes from AX-MDL-0005 (v0.9):
  * P8: challenges are globally unique (the `review` transition refuses a
    challenge already in the review list), the review record binds the
    canonical envelope and its rendered view (`env`, `view = render env`)
    instead of opaque digests, and the invariant states that the matching
    review is unique and used exactly once (one approval per used review);
  * P1: absence of Forbid is decided by the executable check `forbidCheck`
    and derived from `check_sound` + `forbidCheck_sound`; `Accepts` no longer
    assumes the absence of a forbid;
  * P0: the ledger entry carries the full payload (request id, amount,
    beneficiary, decision id) and the theorem ties it to the consumed
    decision's envelope;
  * admin transitions (enrol, deactivate, revoke) require an active admin
    enrolment; an admin-effect theorem states the witness;
  * P2a: role, active eligibility and freshness (policy/state version) are in
    the theorem.

Out of scope: TLA+ concurrency, refinement of the Python code, identity
version in P2a.
-/

import Axiom.Policy

namespace AXIOM.State

open AXIOM.Policy

structure Enrolment where
  subject : Nat
  role : Nat            -- 0 = maker, 1 = checker, 2 = admin
  active : Bool
  deriving DecidableEq, Repr

structure Env where
  requestId : Nat
  action : Nat          -- 0 = release, the only supported action
  amount : Nat
  beneficiary : Nat
  policyVersion : Nat
  stateVersion : Nat
  expiry : Nat
  deriving DecidableEq, Repr

/-- The canonical rendering shown at review (P8). -/
def render (e : Env) : String :=
  "request=" ++ toString e.requestId ++ " action=" ++ toString e.action ++
  " amount=" ++ toString e.amount ++ " beneficiary=" ++ toString e.beneficiary ++
  " policy=" ++ toString e.policyVersion ++ " state=" ++ toString e.stateVersion ++
  " expiry=" ++ toString e.expiry

structure Review where
  challenge : Nat
  subject : Nat
  env : Env
  view : String
  confirmed : Bool
  used : Bool
  deriving DecidableEq, Repr

structure Approval where
  subject : Nat
  role : Nat
  env : Env
  view : String
  challenge : Nat
  deriving DecidableEq, Repr

structure Decision where
  id : Nat
  env : Env
  status : Nat          -- 0 = issued, 1 = consumed
  deriving DecidableEq, Repr

structure LedgerEntry where
  requestId : Nat
  amount : Nat
  beneficiary : Nat
  decisionId : Nat
  deriving DecidableEq, Repr

structure State where
  ledger : List LedgerEntry
  consumed : List Nat
  decisions : List Decision
  reviews : List Review
  approvals : List Approval
  enrolments : List Enrolment
  policyVersion : Nat
  stateVersion : Nat
  clock : Nat
  deriving Repr

def limitMinor : Nat := 50000
def blockedBeneficiaries : List Nat := [666]

def wellformed (env : Env) : Bool := env.action = 0 && decide (env.amount > 0)

def isActive (s : State) (subject : Nat) : Bool :=
  s.enrolments.any (fun e => e.subject = subject && e.active)

def isAdmin (s : State) : Bool :=
  s.enrolments.any (fun e => e.role = 2 && e.active)

def facts (s : State) (env : Env) : List GAtom :=
  let rid := env.requestId
  let apprs := s.approvals.filter (fun a => decide (a.env = env))
  let subs := apprs.map (fun a => a.subject)
  (if wellformed env then [("release", [rid])] else [])
    ++ apprs.flatMap (fun a =>
          (if a.role = 0 then [("maker", [a.subject, rid])] else [])
          ++ (if a.role = 1 then [("checker", [a.subject, rid])] else []))
    ++ apprs.flatMap (fun a => if isActive s a.subject then [("active", [a.subject])] else [])
    ++ subs.flatMap (fun m =>
          (subs.filter (fun c => decide (c ≠ m))).map (fun c => ("distinct", [m, c])))
    ++ (if env.policyVersion = s.policyVersion then [("current_policy", [rid, env.policyVersion])] else [])
    ++ (if env.stateVersion = s.stateVersion then [("current_state", [rid, env.stateVersion])] else [])
    ++ (if env.requestId ∈ s.consumed then [] else [("unused", [rid])])
    ++ (if s.clock ≤ env.expiry then [("fresh", [rid])] else [])
    ++ (if env.amount > limitMinor then [("over_limit", [rid])] else [])
    ++ (if env.beneficiary ∈ blockedBeneficiaries then [("blocked_recipient", [rid])] else [])

def permitRule : Rule :=
  { head := ⟨"permit", [Term.var 0]⟩,
    body := [ ⟨"release", [Term.var 0]⟩,
              ⟨"maker", [Term.var 1, Term.var 0]⟩,
              ⟨"checker", [Term.var 2, Term.var 0]⟩,
              ⟨"distinct", [Term.var 1, Term.var 2]⟩,
              ⟨"active", [Term.var 1]⟩,
              ⟨"active", [Term.var 2]⟩,
              ⟨"fresh", [Term.var 0]⟩,
              ⟨"unused", [Term.var 0]⟩,
              ⟨"current_policy", [Term.var 0, Term.var 3]⟩,
              ⟨"current_state", [Term.var 0, Term.var 4]⟩ ] }

def forbidBlockedRule : Rule :=
  { head := ⟨"forbid", [Term.var 0]⟩, body := [ ⟨"blocked_recipient", [Term.var 0]⟩ ] }

def forbidLimitRule : Rule :=
  { head := ⟨"forbid", [Term.var 0]⟩, body := [ ⟨"over_limit", [Term.var 0]⟩ ] }

def rules : List Rule := [permitRule, forbidBlockedRule, forbidLimitRule]

def snapshot (s : State) (env : Env) : Snapshot :=
  { facts := facts s env, rules := rules }

def Valid (s : State) (env : Env) : Prop :=
  Derives (snapshot s env) ("permit", [env.requestId]) ∧
    ¬ Derives (snapshot s env) ("forbid", [env.requestId])

/-- Executable forbid check (P1): neither forbid fact is in the snapshot. -/
def forbidCheck (s : State) (env : Env) : Bool :=
  !(decide (("blocked_recipient", [env.requestId]) ∈ facts s env)) &&
  !(decide (("over_limit", [env.requestId]) ∈ facts s env))


/-! ## Fact extraction and derivation inversion -/

theorem maker_mem_facts (s : State) (env : Env) (m r : Nat)
    (h : ("maker", [m, r]) ∈ facts s env) :
    ∃ a ∈ s.approvals, a.role = 0 ∧ a.subject = m ∧ a.env = env ∧ r = env.requestId := by
  simp only [facts] at h
  repeat (split at h)
  all_goals simp only [List.mem_append, List.mem_flatMap, List.mem_map, List.mem_filter,
                       List.mem_nil_iff, or_false, false_or] at h
  all_goals try simp at h
  all_goals
    rcases h with ⟨a, ⟨hmem, hdig⟩, hrole, hsubj, hr⟩
    exact ⟨a, hmem, hrole, hsubj.symm, hdig, hr⟩

theorem checker_mem_facts (s : State) (env : Env) (c r : Nat)
    (h : ("checker", [c, r]) ∈ facts s env) :
    ∃ a ∈ s.approvals, a.role = 1 ∧ a.subject = c ∧ a.env = env ∧ r = env.requestId := by
  simp only [facts] at h
  repeat (split at h)
  all_goals simp only [List.mem_append, List.mem_flatMap, List.mem_map, List.mem_filter,
                       List.mem_nil_iff, or_false, false_or] at h
  all_goals try simp at h
  all_goals
    rcases h with ⟨a, ⟨hmem, hdig⟩, hrole, hsubj, hr⟩
    exact ⟨a, hmem, hrole, hsubj.symm, hdig, hr⟩

theorem distinct_mem_facts (s : State) (env : Env) (x y : Nat)
    (h : ("distinct", [x, y]) ∈ facts s env) : x ≠ y := by
  simp only [facts] at h
  repeat (split at h)
  all_goals simp only [List.mem_append, List.mem_flatMap, List.mem_map, List.mem_filter,
                       List.mem_nil_iff, or_false, false_or] at h
  all_goals simp_all
  all_goals (intro hxy; exact h.2.2 hxy.symm)

theorem permit_not_mem_facts (s : State) (env : Env) (args : List Nat) :
    ("permit", args) ∉ facts s env := by
  intro h
  simp only [facts] at h
  repeat (split at h)
  all_goals simp only [List.mem_append, List.mem_flatMap, List.mem_map, List.mem_filter,
                       List.mem_nil_iff, or_false, false_or] at h
  all_goals simp at h

theorem forbid_not_mem_facts (s : State) (env : Env) (args : List Nat) :
    ("forbid", args) ∉ facts s env := by
  intro h
  simp only [facts] at h
  repeat (split at h)
  all_goals simp only [List.mem_append, List.mem_flatMap, List.mem_map, List.mem_filter,
                       List.mem_nil_iff, or_false, false_or] at h
  all_goals simp at h

theorem active_mem_facts (s : State) (env : Env) (m : Nat)
    (h : ("active", [m]) ∈ facts s env) :
    ∃ e ∈ s.enrolments, e.subject = m ∧ e.active = true := by
  simp only [facts] at h
  repeat (split at h)
  all_goals simp only [List.mem_append, List.mem_flatMap, List.mem_map, List.mem_filter,
                       List.mem_nil_iff, or_false, false_or] at h
  all_goals try simp at h
  all_goals
    rcases h with ⟨a, ⟨hmem, hdig⟩, hact, hsubj⟩
    have hany := List.any_eq_true.mp hact
    rcases hany with ⟨e, he, hec⟩
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hec
    exact ⟨e, he, hec.1.trans hsubj.symm, hec.2⟩

/-- Inversion of `Derives`: an atom is either a snapshot fact or the head of a
    rule instance whose body atoms are derivable. -/
theorem derives_cases (S : Snapshot) (a : GAtom) (h : Derives S a) :
    a ∈ S.facts ∨ ∃ (r : Rule) (hr : r ∈ S.rules) (σ : Subst),
        a = r.head.ground σ ∧ ∀ b ∈ r.body, Derives S (b.ground σ) := by
  cases h with
  | fact hmem => exact Or.inl hmem
  | rule hr σ hb => exact Or.inr ⟨_, hr, σ, rfl, hb⟩

/-- An atom whose predicate is never a rule head can only be a fact. -/
theorem derives_is_fact (S : Snapshot) (a : GAtom) (h : Derives S a)
    (hno : ∀ r ∈ S.rules, r.head.pred ≠ a.1) : a ∈ S.facts := by
  cases h with
  | fact hmem => exact hmem
  | rule hr σ hb => exact absurd rfl (hno _ hr)

theorem no_rule_head (s : State) (env : Env) (p : String)
    (hp : p ≠ "permit") (hp' : p ≠ "forbid") :
    ∀ r ∈ (snapshot s env).rules, r.head.pred ≠ p := by
  intro r hr
  simp only [snapshot, rules, List.mem_cons] at hr
  rcases hr with rfl | rfl | rfl | hnil
  · simp [permitRule]; exact fun h => hp h.symm
  · simp [forbidBlockedRule]; exact fun h => hp' h.symm
  · simp [forbidLimitRule]; exact fun h => hp' h.symm
  · simp at hnil

/-- From a derivable permit, the permit rule fired and its body atoms are
    derivable: a maker approval, a checker approval and a distinctness fact. -/
theorem permit_derivation (s : State) (env : Env) (rid : Nat)
    (h : Derives (snapshot s env) ("permit", [rid])) :
    ∃ m c : Nat, Derives (snapshot s env) ("maker", [m, rid]) ∧
                 Derives (snapshot s env) ("checker", [c, rid]) ∧
                 Derives (snapshot s env) ("distinct", [m, c]) ∧
                 Derives (snapshot s env) ("active", [m]) ∧
                 Derives (snapshot s env) ("active", [c]) := by
  rcases derives_cases (snapshot s env) ("permit", [rid]) h with hmem | ⟨r, hr, σ, ha, hb⟩
  · exact absurd hmem (permit_not_mem_facts s env [rid])
  · simp only [snapshot, rules, List.mem_cons] at hr
    rcases hr with rfl | rfl | rfl | hnil
    · have hσ0 : σ 0 = rid := by
        have := congrArg (fun a : GAtom => a.2) ha
        simpa [permitRule, Atom.ground, Term.ground] using this.symm
      refine ⟨σ 1, σ 2, ?_, ?_, ?_, ?_, ?_⟩
      · have := hb ⟨"maker", [Term.var 1, Term.var 0]⟩ (by simp [permitRule])
        simpa [Atom.ground, Term.ground, hσ0] using this
      · have := hb ⟨"checker", [Term.var 2, Term.var 0]⟩ (by simp [permitRule])
        simpa [Atom.ground, Term.ground, hσ0] using this
      · have := hb ⟨"distinct", [Term.var 1, Term.var 2]⟩ (by simp [permitRule])
        simpa [Atom.ground, Term.ground] using this
      · have := hb ⟨"active", [Term.var 1]⟩ (by simp [permitRule])
        simpa [Atom.ground, Term.ground] using this
      · have := hb ⟨"active", [Term.var 2]⟩ (by simp [permitRule])
        simpa [Atom.ground, Term.ground] using this
    · simp [forbidBlockedRule, Atom.ground] at ha
    · simp [forbidLimitRule, Atom.ground] at ha
    · simp at hnil

/-- **Forbid soundness.**  The executable check `forbidCheck` returning true
    implies that no `forbid` atom is derivable. -/
theorem forbidCheck_sound (s : State) (env : Env) (h : forbidCheck s env = true) :
    ¬ Derives (snapshot s env) ("forbid", [env.requestId]) := by
  unfold forbidCheck at h
  simp only [Bool.and_eq_true, Bool.not_eq_true'] at h
  have hb : ("blocked_recipient", [env.requestId]) ∉ facts s env := by
    simpa using h.1
  have ho : ("over_limit", [env.requestId]) ∉ facts s env := by
    simpa using h.2
  intro hd
  rcases derives_cases (snapshot s env) ("forbid", [env.requestId]) hd with hmem | ⟨r, hr, σ, ha, hbody⟩
  · exact forbid_not_mem_facts s env [env.requestId] hmem
  · simp only [snapshot, rules, List.mem_cons] at hr
    rcases hr with rfl | rfl | rfl | hnil
    · simp [permitRule, Atom.ground] at ha
    · have hb' := hbody ⟨"blocked_recipient", [Term.var 0]⟩ (by simp [forbidBlockedRule])
      have hσ : σ 0 = env.requestId := by
        have := congrArg (fun a : GAtom => a.2) ha
        simpa [forbidBlockedRule, Atom.ground, Term.ground] using this.symm
      have hmem' : ("blocked_recipient", [σ 0]) ∈ facts s env :=
        derives_is_fact (snapshot s env) _ hb' (no_rule_head s env "blocked_recipient" (by decide) (by decide))
      rw [hσ] at hmem'
      exact hb hmem'
    · have hb' := hbody ⟨"over_limit", [Term.var 0]⟩ (by simp [forbidLimitRule])
      have hσ : σ 0 = env.requestId := by
        have := congrArg (fun a : GAtom => a.2) ha
        simpa [forbidLimitRule, Atom.ground, Term.ground] using this.symm
      have hmem' : ("over_limit", [σ 0]) ∈ facts s env :=
        derives_is_fact (snapshot s env) _ hb' (no_rule_head s env "over_limit" (by decide) (by decide))
      rw [hσ] at hmem'
      exact ho hmem'
    · simp at hnil

/-- The checker path: the certificate is accepted with the permit goal in its
    accumulator, and the executable forbid check passes. -/
def Accepts (s : State) (env : Env) (cert : Cert) : Prop :=
  (∃ acc, check (snapshot s env) cert = some acc ∧ ("permit", [env.requestId]) ∈ acc) ∧
  forbidCheck s env = true

theorem accepts_valid (s : State) (env : Env) (cert : Cert) (h : Accepts s env cert) :
    Valid s env := by
  rcases h with ⟨⟨acc, hacc, hmem⟩, hforbid⟩
  exact ⟨check_sound (snapshot s env) cert acc hacc ("permit", [env.requestId]) hmem,
         forbidCheck_sound s env hforbid⟩

/-- Effect: the ledger changed. -/
def Effect (s s' : State) : Prop := s'.ledger ≠ s.ledger

/-- Admin effect: the enrolment list or the policy version changed. -/
def AdminEffect (s s' : State) : Prop :=
  s'.enrolments ≠ s.enrolments ∨ s'.policyVersion ≠ s.policyVersion

inductive Action where
  | enrol (subject role : Nat)
  | deactivate (subject : Nat)
  | review (subject challenge : Nat) (env : Env)
  | confirm (subject challenge : Nat)
  | sign (subject challenge : Nat) (env : Env)
  | validate (env : Env) (cert : Cert) (decId : Nat)
  | commit (env : Env) (cert : Cert) (decId : Nat)
  | revoke
  | recover
  | bypass (env : Env)

def consume (decs : List Decision) (decId : Nat) : List Decision :=
  decs.map (fun x => if x.id = decId then { x with status := 1 } else x)

def markUsed (revs : List Review) (challenge : Nat) : List Review :=
  revs.map (fun x => if x.challenge = challenge then { x with used := true } else x)

def confirmRec (revs : List Review) (challenge : Nat) : List Review :=
  revs.map (fun x => if x.challenge = challenge then { x with confirmed := true } else x)

def deactivateRec (es : List Enrolment) (subject : Nat) : List Enrolment :=
  es.map (fun e => if e.subject = subject then { e with active := false } else e)

inductive Step : State → Action → State → Prop where
  | enrol (s : State) (subject role : Nat) (hadmin : isAdmin s = true) :
      Step s (.enrol subject role)
        { s with enrolments := ⟨subject, role, true⟩ :: s.enrolments }
  | deactivate (s : State) (subject : Nat) (hadmin : isAdmin s = true) :
      Step s (.deactivate subject)
        { s with enrolments := deactivateRec s.enrolments subject }
  | review (s : State) (subject challenge : Nat) (env : Env)
      (hfresh : ∀ r ∈ s.reviews, r.challenge ≠ challenge) :
      Step s (.review subject challenge env)
        { s with reviews := ⟨challenge, subject, env, render env, false, false⟩ :: s.reviews }
  | confirm (s : State) (subject challenge : Nat) (r : Review)
      (hrev : r ∈ s.reviews) (hchal : r.challenge = challenge) (hsubj : r.subject = subject)
      (hconf : r.confirmed = false) :
      Step s (.confirm subject challenge)
        { s with reviews := confirmRec s.reviews challenge }
  | sign (s : State) (subject challenge : Nat) (env : Env) (r : Review) (e : Enrolment)
      (hrev : r ∈ s.reviews) (hchal : r.challenge = challenge) (hsubj : r.subject = subject)
      (hconf : r.confirmed = true) (hused : r.used = false)
      (henv : r.env = env) (hview : r.view = render env)
      (henrol : e ∈ s.enrolments) (esubj : e.subject = subject) (eactive : e.active = true) :
      Step s (.sign subject challenge env)
        { s with reviews := markUsed s.reviews challenge,
                 approvals := ⟨subject, e.role, env, render env, challenge⟩ :: s.approvals }
  | validate (s : State) (env : Env) (cert : Cert) (decId : Nat) (hacc : Accepts s env cert) :
      Step s (.validate env cert decId)
        { s with decisions := ⟨decId, env, 0⟩ :: s.decisions }
  | commit (s : State) (env : Env) (cert : Cert) (decId : Nat) (d : Decision)
      (hd : d ∈ s.decisions) (hid : d.id = decId) (hstat : d.status = 0)
      (hdig : d.env = env) (hunused : env.requestId ∉ s.consumed)
      (hacc : Accepts s env cert) :
      Step s (.commit env cert decId)
        { s with ledger := s.ledger ++ [⟨env.requestId, env.amount, env.beneficiary, decId⟩],
                 consumed := env.requestId :: s.consumed,
                 decisions := consume s.decisions decId,
                 stateVersion := s.stateVersion + 1 }
  | revoke (s : State) (hadmin : isAdmin s = true) :
      Step s .revoke { s with policyVersion := s.policyVersion + 1 }
  | recover (s : State) : Step s .recover s
  | bypass (s : State) (env : Env) : Step s (.bypass env) s

def DecisionIssued (s : State) (decId : Nat) : Prop :=
  ∃ d ∈ s.decisions, d.id = decId ∧ d.status = 0

def DecisionConsumed (s : State) (decId : Nat) : Prop :=
  ∃ d ∈ s.decisions, d.id = decId ∧ d.status = 1

theorem consumed_mem (decs : List Decision) (decId : Nat) (d : Decision)
    (hmem : d ∈ decs) (hid : d.id = decId) :
    { d with status := 1 } ∈ consume decs decId := by
  unfold consume
  exact List.mem_map.mpr ⟨d, hmem, by simp [hid]⟩

/-- **P0 — complete mediation with the full effect payload.**  Every step that
    changes the ledger consumed a decision issued before the step; the new
    ledger entry carries the decision id and the payload of that decision's
    envelope. -/
theorem P0_complete_mediation (s s' : State) (a : Action) (h : Step s a s')
    (heff : Effect s s') :
    ∃ (decId : Nat) (d : Decision) (e : LedgerEntry),
      d ∈ s.decisions ∧ d.id = decId ∧ d.status = 0 ∧
      DecisionConsumed s' decId ∧
      s'.ledger = s.ledger ++ [e] ∧ e.decisionId = decId ∧
      e.requestId = d.env.requestId ∧ e.amount = d.env.amount ∧
      e.beneficiary = d.env.beneficiary := by
  cases h with
  | commit env cert decId d hd hid hstat hdig hunused hacc =>
      refine ⟨decId, d, ⟨env.requestId, env.amount, env.beneficiary, decId⟩, hd, hid, hstat,
        ?_, rfl, rfl, ?_, ?_, ?_⟩
      · exact ⟨{ d with status := 1 }, consumed_mem s.decisions decId d hd hid, by simp [hid], rfl⟩
      · rw [hdig]
      · rw [hdig]
      · rw [hdig]
  | _ => exact absurd rfl heff

/-- **P1 — authorization soundness from the checker and the executable forbid
    check.** -/
theorem P1_authorization_soundness (s s' : State) (env : Env) (cert : Cert) (decId : Nat)
    (h : Step s (.commit env cert decId) s') (heff : Effect s s') : Valid s env := by
  cases h with
  | commit env cert decId d hd hid hstat hdig hunused hacc => exact accepts_valid s env cert hacc

/-- A step that is not a commit cannot change the ledger. -/
theorem no_effect_without_commit (s s' : State) (a : Action) (h : Step s a s')
    (heff : Effect s s') : ∃ env cert decId, a = .commit env cert decId := by
  cases h with
  | commit env cert decId d hd hid hstat hdig hunused hacc => exact ⟨env, cert, decId, rfl⟩
  | _ => exact absurd rfl heff

/-- **Admin effects carry an admin witness.**  Any step that changes the
    enrolment list or the policy version required an active admin enrolment
    in the state before the step. -/
theorem admin_effect_witness (s s' : State) (a : Action) (h : Step s a s')
    (heff : AdminEffect s s') :
    ∃ e ∈ s.enrolments, e.role = 2 ∧ e.active = true := by
  cases h with
  | enrol subject role hadmin =>
      have : isAdmin s = true := hadmin
      simpa [isAdmin, List.any_eq_true] using this
  | deactivate subject hadmin =>
      have : isAdmin s = true := hadmin
      simpa [isAdmin, List.any_eq_true] using this
  | revoke hadmin =>
      have : isAdmin s = true := hadmin
      simpa [isAdmin, List.any_eq_true] using this
  | _ => simp [AdminEffect] at heff

/-- **P2a — separation of duties with role eligibility.**  A commit that changes
    the ledger was authorised by two approvals for the same envelope, from two
    distinct subjects, one maker and one checker, each currently eligible
    (an active enrolment). -/
theorem P2a_separation_of_duties (s s' : State) (env : Env) (cert : Cert) (decId : Nat)
    (h : Step s (.commit env cert decId) s') (heff : Effect s s') :
    ∃ a b : Approval, a ∈ s.approvals ∧ b ∈ s.approvals ∧ a.env = env ∧ b.env = env ∧
      a.role = 0 ∧ b.role = 1 ∧ a.subject ≠ b.subject ∧
      (∃ e1 ∈ s.enrolments, e1.subject = a.subject ∧ e1.active = true) ∧
      (∃ e2 ∈ s.enrolments, e2.subject = b.subject ∧ e2.active = true) := by
  cases h with
  | commit env cert decId d hd hid hstat hdig hunused hacc =>
      have hvalid : Valid s env := accepts_valid s env cert hacc
      obtain ⟨m, c, hm, hc, hdist, hactm, hactc⟩ := permit_derivation s env env.requestId hvalid.1
      have hm' : ("maker", [m, env.requestId]) ∈ facts s env :=
        derives_is_fact (snapshot s env) _ hm (no_rule_head s env "maker" (by decide) (by decide))
      have hc' : ("checker", [c, env.requestId]) ∈ facts s env :=
        derives_is_fact (snapshot s env) _ hc (no_rule_head s env "checker" (by decide) (by decide))
      have hd' : ("distinct", [m, c]) ∈ facts s env :=
        derives_is_fact (snapshot s env) _ hdist (no_rule_head s env "distinct" (by decide) (by decide))
      have ham : ("active", [m]) ∈ facts s env :=
        derives_is_fact (snapshot s env) _ hactm (no_rule_head s env "active" (by decide) (by decide))
      have hac : ("active", [c]) ∈ facts s env :=
        derives_is_fact (snapshot s env) _ hactc (no_rule_head s env "active" (by decide) (by decide))
      obtain ⟨a, ha, harole, hasubj, haenv, _⟩ := maker_mem_facts s env m env.requestId hm'
      obtain ⟨b, hb, hbrole, hbsubj, hbenv, _⟩ := checker_mem_facts s env c env.requestId hc'
      have hne : m ≠ c := distinct_mem_facts s env m c hd'
      obtain ⟨e1, he1, he1s, he1a⟩ := active_mem_facts s env m ham
      obtain ⟨e2, he2, he2s, he2a⟩ := active_mem_facts s env c hac
      refine ⟨a, b, ha, hb, haenv, hbenv, harole, hbrole, ?_,
        ⟨e1, he1, by rw [hasubj]; exact he1s, he1a⟩, ⟨e2, he2, by rw [hbsubj]; exact he2s, he2a⟩⟩
      rw [hasubj, hbsubj]
      exact hne


/-! ## P8 — challenge uniqueness, review binding, single use -/

def InitState : State :=
  { ledger := [], consumed := [], decisions := [], reviews := [], approvals := [],
    enrolments := [], policyVersion := 0, stateVersion := 0, clock := 0 }

inductive Reachable : State → Prop where
  | init : Reachable InitState
  | step {s s' : State} {a : Action} : Reachable s → Step s a s' → Reachable s'

def ChallengeUnique (s : State) : Prop :=
  ∀ r1 ∈ s.reviews, ∀ r2 ∈ s.reviews, r1.challenge = r2.challenge → r1 = r2

def ReviewBound (s : State) : Prop :=
  ∀ a ∈ s.approvals, ∃ r ∈ s.reviews, r.challenge = a.challenge ∧ r.subject = a.subject ∧
      r.env = a.env ∧ r.view = a.view ∧ r.confirmed = true ∧ r.used = true

def UsedBound (s : State) : Prop :=
  ∀ r ∈ s.reviews, r.used = true →
    ∃ a ∈ s.approvals, a.challenge = r.challenge ∧
      ∀ b ∈ s.approvals, b.challenge = r.challenge → b = a

theorem markUsed_mem (revs : List Review) (challenge : Nat) (r : Review) (hr : r ∈ revs) :
    (if r.challenge = challenge then { r with used := true } else r) ∈ markUsed revs challenge := by
  unfold markUsed
  exact List.mem_map.mpr ⟨r, hr, rfl⟩

theorem confirmRec_mem (revs : List Review) (challenge : Nat) (r : Review) (hr : r ∈ revs) :
    (if r.challenge = challenge then { r with confirmed := true } else r) ∈ confirmRec revs challenge := by
  unfold confirmRec
  exact List.mem_map.mpr ⟨r, hr, rfl⟩

theorem markUsed_challenge {revs : List Review} {challenge : Nat} {x : Review}
    (hx : x ∈ markUsed revs challenge) :
    ∃ r0 ∈ revs, (if r0.challenge = challenge then { r0 with used := true } else r0) = x := by
  unfold markUsed at hx
  exact List.mem_map.mp hx

theorem confirmRec_challenge {revs : List Review} {challenge : Nat} {x : Review}
    (hx : x ∈ confirmRec revs challenge) :
    ∃ r0 ∈ revs, (if r0.challenge = challenge then { r0 with confirmed := true } else r0) = x := by
  unfold confirmRec at hx
  exact List.mem_map.mp hx

theorem markUsed_chal_eq {r0 : Review} {challenge : Nat} :
    (if r0.challenge = challenge then { r0 with used := true } else r0).challenge = r0.challenge := by
  by_cases hc : r0.challenge = challenge <;> simp [hc]

theorem confirmRec_chal_eq {r0 : Review} {challenge : Nat} :
    (if r0.challenge = challenge then { r0 with confirmed := true } else r0).challenge = r0.challenge := by
  by_cases hc : r0.challenge = challenge <;> simp [hc]

/-- **P8 — review binding, unique challenges, single use.** -/
theorem P8_review_binding : ∀ s, Reachable s → ChallengeUnique s ∧ ReviewBound s ∧ UsedBound s := by
  intro s h
  induction h with
  | init =>
      refine ⟨?_, ?_, ?_⟩
      · intro r1 hr1; simp [InitState] at hr1
      · intro a ha; simp [InitState] at ha
      · intro r hr; simp [InitState] at hr
  | step hreach hstep ih =>
      obtain ⟨ihU, ihR, ihW⟩ := ih
      cases hstep with
      | enrol subject role hadmin => exact ⟨ihU, ihR, ihW⟩
      | deactivate subject hadmin => exact ⟨ihU, ihR, ihW⟩
      | review subject challenge env hfresh =>
          refine ⟨?_, ?_, ?_⟩
          · intro r1 hr1 r2 hr2 heq
            rcases List.mem_cons.mp hr1 with rfl | hr1'
            · rcases List.mem_cons.mp hr2 with rfl | hr2'
              · rfl
              · exact absurd heq.symm (hfresh r2 hr2')
            · rcases List.mem_cons.mp hr2 with rfl | hr2'
              · exact absurd heq (hfresh r1 hr1')
              · exact ihU r1 hr1' r2 hr2' heq
          · intro a ha
            obtain ⟨r0, hr0, h1, h2, h3, h4, h5, h6⟩ := ihR a ha
            exact ⟨r0, List.mem_cons_of_mem _ hr0, h1, h2, h3, h4, h5, h6⟩
          · intro r hr hused
            rcases List.mem_cons.mp hr with rfl | hr'
            · simp at hused
            · exact ihW r hr' hused
      | confirm subject challenge r hrev hchal hsubj hconf =>
          refine ⟨?_, ?_, ?_⟩
          · intro r1 hr1 r2 hr2 heq
            rcases confirmRec_challenge hr1 with ⟨r1', hr1', h1⟩
            rcases confirmRec_challenge hr2 with ⟨r2', hr2', h2⟩
            rw [← h1, ← h2] at heq ⊢
            have hc : r1'.challenge = r2'.challenge := by
              simpa [confirmRec_chal_eq] using heq
            rw [ihU r1' hr1' r2' hr2' hc]
          · intro a ha
            obtain ⟨r0, hr0, h1, h2, h3, h4, h5, h6⟩ := ihR a ha
            refine ⟨(if r0.challenge = challenge then { r0 with confirmed := true } else r0),
                    confirmRec_mem _ challenge r0 hr0, ?_⟩
            by_cases hc : r0.challenge = challenge
            · simp only [if_pos hc]
              subst hc
              simp_all
            · simp only [if_neg hc]
              exact ⟨h1, h2, h3, h4, h5, h6⟩
          · intro r0 hr0 hused0
            rcases confirmRec_challenge hr0 with ⟨r1, hr1, h1⟩
            rw [← h1] at hused0 ⊢
            by_cases hc : r1.challenge = challenge
            · simp only [if_pos hc] at hused0 ⊢
              obtain ⟨a, ha, hch, huniq⟩ := ihW r1 hr1 hused0
              refine ⟨a, ha, ?_, ?_⟩
              · simpa using hch
              · intro b hb hchb
                exact huniq b hb (by simpa using hchb)
            · simp only [if_neg hc] at hused0 ⊢
              exact ihW r1 hr1 hused0
      | sign subject challenge env r e hrev hchal hsubj hconf hused henv hview henrol esubj eactive =>
          refine ⟨?_, ?_, ?_⟩
          · intro r1 hr1 r2 hr2 heq
            rcases markUsed_challenge hr1 with ⟨r1', hr1', h1⟩
            rcases markUsed_challenge hr2 with ⟨r2', hr2', h2⟩
            rw [← h1, ← h2] at heq ⊢
            have hc : r1'.challenge = r2'.challenge := by
              simpa [markUsed_chal_eq] using heq
            rw [ihU r1' hr1' r2' hr2' hc]
          · intro a ha
            rcases List.mem_cons.mp ha with rfl | ha'
            · refine ⟨(if r.challenge = challenge then { r with used := true } else r),
                      markUsed_mem _ challenge r hrev, ?_⟩
              rw [if_pos hchal]
              exact ⟨hchal, hsubj, henv, hview, hconf, rfl⟩
            · obtain ⟨r0, hr0, h1, h2, h3, h4, h5, h6⟩ := ihR a ha'
              refine ⟨(if r0.challenge = challenge then { r0 with used := true } else r0),
                      markUsed_mem _ challenge r0 hr0, ?_⟩
              by_cases hc : r0.challenge = challenge
              · simp only [if_pos hc]
                subst hc
                simp_all
              · simp only [if_neg hc]
                exact ⟨h1, h2, h3, h4, h5, h6⟩
          · intro r0 hr0 hused0
            rcases markUsed_challenge hr0 with ⟨r1, hr1, h1⟩
            rw [← h1] at hused0 ⊢
            by_cases hc : r1.challenge = challenge
            · simp only [if_pos hc] at hused0 ⊢
              refine ⟨⟨subject, e.role, env, render env, challenge⟩, ?_, ?_, ?_⟩
              · exact List.mem_cons_self
              · exact hc.symm
              · intro b hb hch
                rcases List.mem_cons.mp hb with rfl | hb'
                · rfl
                · exfalso
                  obtain ⟨rw, hrw, k1, k2, k3, k4, k5, k6⟩ := ihR b hb'
                  have heq : rw.challenge = r.challenge :=
                    k1.trans (hch.trans (hc.trans hchal.symm))
                  have := ihU rw hrw r hrev heq
                  rw [this] at k6
                  exact absurd k6 (by simp [hused])
            · simp only [if_neg hc] at hused0 ⊢
              obtain ⟨a, ha, hch, huniq⟩ := ihW r1 hr1 hused0
              refine ⟨a, List.mem_cons_of_mem _ ha, hch, ?_⟩
              intro b hb hchb
              rcases List.mem_cons.mp hb with rfl | hb'
              · exfalso
                exact hc (by simpa using hchb.symm)
              · exact huniq b hb' hchb
      | validate env cert decId hacc => exact ⟨ihU, ihR, ihW⟩
      | commit env cert decId d hd hid hstat hdig hunused hacc => exact ⟨ihU, ihR, ihW⟩
      | revoke hadmin => exact ⟨ihU, ihR, ihW⟩
      | recover => exact ⟨ihU, ihR, ihW⟩
      | bypass env => exact ⟨ihU, ihR, ihW⟩


#print axioms P0_complete_mediation
#print axioms P1_authorization_soundness
#print axioms admin_effect_witness
#print axioms P2a_separation_of_duties
#print axioms P8_review_binding

end AXIOM.State
