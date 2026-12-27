/-
AXIOM — model revision AX-MDL-0005 (v0.9)
Execution model with explicit transitions and the authorization theorems.

Changes from AX-MDL-0003 (v0.7):
  * the `commit` transition no longer assumes `Valid`: it requires the
    certificate checker to accept the certificate for the permit goal
    (`Accepts`), and P1 is derived from `check_sound` (P-SOUND, AX-MDL-0001);
  * the one `approve` constructor is replaced by explicit transitions:
    enrolment (admin), deactivation (admin), review, confirmation, signing,
    validate, commit, revoke, recovery and the adversarial bypass attempt;
  * P2a and P8 are stated over the approvals that the commit's own checker
    accepted, and proved from the derivation, not assumed;
  * P7 is a reachable lawful release (a concrete trace).

Out of scope: TLA+ concurrency (proofs/tla), refinement of the Python code.
-/

import Axiom.Policy

namespace AXIOM.State

open AXIOM.Policy

structure Enrolment where
  subject : Nat
  role : Nat            -- 0 = maker, 1 = checker
  active : Bool
  deriving DecidableEq, Repr

structure Review where
  challenge : Nat
  subject : Nat
  envDigest : Nat
  viewDigest : Nat
  confirmed : Bool
  used : Bool
  deriving DecidableEq, Repr

structure Approval where
  subject : Nat
  role : Nat
  envDigest : Nat
  viewDigest : Nat
  challenge : Nat
  deriving DecidableEq, Repr

structure Decision where
  id : Nat
  envDigest : Nat
  requestId : Nat
  status : Nat          -- 0 = issued, 1 = consumed
  deriving DecidableEq, Repr

/-- The canonical release envelope (typed fields used by the policy). -/
structure Env where
  requestId : Nat
  digest : Nat
  viewDigest : Nat
  action : Nat          -- 0 = release, the only supported action
  amount : Nat
  beneficiary : Nat
  policyVersion : Nat
  stateVersion : Nat
  expiry : Nat
  deriving DecidableEq, Repr

structure State where
  ledger : List Nat
  ledgerDec : List Nat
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

/-- CR10: input semantics.  Only the release action with a positive amount is
    well formed. -/
def wellformed (env : Env) : Bool := env.action = 0 && decide (env.amount > 0)

/-- CR09: a subject is active if an enrolment record says so. -/
def isActive (s : State) (subject : Nat) : Bool :=
  s.enrolments.any (fun e => e.subject = subject && e.active)

/-- Facts from trusted state and the envelope. -/
def facts (s : State) (env : Env) : List GAtom :=
  let rid := env.requestId
  let apprs := s.approvals.filter (fun a => a.envDigest = env.digest)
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

/-- The checker path: the certificate is accepted with the permit goal in its
    accumulator, and no forbid is derivable.  This is what `validate` and
    `commit` require — `Valid` is not assumed anywhere. -/
def Accepts (s : State) (env : Env) (cert : Cert) : Prop :=
  (∃ acc, check (snapshot s env) cert = some acc ∧ ("permit", [env.requestId]) ∈ acc) ∧
    ¬ Derives (snapshot s env) ("forbid", [env.requestId])

/-- P-SOUND (AX-MDL-0001) turns an accepted certificate into `Valid`. -/
theorem accepts_valid (s : State) (env : Env) (cert : Cert) (h : Accepts s env cert) :
    Valid s env := by
  rcases h with ⟨⟨acc, hacc, hmem⟩, hforbid⟩
  exact ⟨check_sound (snapshot s env) cert acc hacc ("permit", [env.requestId]) hmem, hforbid⟩

def Effect (s s' : State) : Prop := s'.ledger ≠ s.ledger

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
  | enrol (s : State) (subject role : Nat) :
      Step s (.enrol subject role)
        { s with enrolments := ⟨subject, role, true⟩ :: s.enrolments }
  | deactivate (s : State) (subject : Nat) :
      Step s (.deactivate subject)
        { s with enrolments := deactivateRec s.enrolments subject }
  | review (s : State) (subject challenge : Nat) (env : Env) :
      Step s (.review subject challenge env)
        { s with reviews := ⟨challenge, subject, env.digest, env.viewDigest, false, false⟩ :: s.reviews }
  | confirm (s : State) (subject challenge : Nat) (r : Review)
      (hrev : r ∈ s.reviews) (hchal : r.challenge = challenge) (hsubj : r.subject = subject)
      (hconf : r.confirmed = false) :
      Step s (.confirm subject challenge)
        { s with reviews := confirmRec s.reviews challenge }
  | sign (s : State) (subject challenge : Nat) (env : Env) (r : Review) (e : Enrolment)
      (hrev : r ∈ s.reviews) (hchal : r.challenge = challenge) (hsubj : r.subject = subject)
      (hconf : r.confirmed = true) (hused : r.used = false)
      (hdig : r.envDigest = env.digest) (hview : r.viewDigest = env.viewDigest)
      (henrol : e ∈ s.enrolments) (esubj : e.subject = subject) (eactive : e.active = true) :
      Step s (.sign subject challenge env)
        { s with reviews := markUsed s.reviews challenge,
                 approvals := ⟨subject, e.role, env.digest, env.viewDigest, challenge⟩ :: s.approvals }
  | validate (s : State) (env : Env) (cert : Cert) (decId : Nat) (hacc : Accepts s env cert) :
      Step s (.validate env cert decId)
        { s with decisions := ⟨decId, env.digest, env.requestId, 0⟩ :: s.decisions }
  | commit (s : State) (env : Env) (cert : Cert) (decId : Nat) (d : Decision)
      (hd : d ∈ s.decisions) (hid : d.id = decId) (hstat : d.status = 0)
      (hdig : d.envDigest = env.digest) (hunused : env.requestId ∉ s.consumed)
      (hacc : Accepts s env cert) :
      Step s (.commit env cert decId)
        { s with ledger := s.ledger ++ [env.requestId],
                 ledgerDec := s.ledgerDec ++ [decId],
                 consumed := env.requestId :: s.consumed,
                 decisions := consume s.decisions decId,
                 stateVersion := s.stateVersion + 1 }
  | revoke (s : State) : Step s .revoke { s with policyVersion := s.policyVersion + 1 }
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

/-- **P0 — complete mediation.**  Every step that changes the ledger consumed a
    decision that was issued before the step, and the ledger grows by exactly
    one entry carrying that decision id. -/
theorem P0_complete_mediation (s s' : State) (a : Action) (h : Step s a s')
    (heff : Effect s s') :
    ∃ decId r, DecisionIssued s decId ∧ DecisionConsumed s' decId ∧
      s'.ledger = s.ledger ++ [r] ∧ s'.ledgerDec = s.ledgerDec ++ [decId] := by
  cases h with
  | commit env cert decId d hd hid hstat hdig hunused hacc =>
      refine ⟨decId, env.requestId, ⟨d, hd, hid, hstat⟩, ?_, rfl, rfl⟩
      exact ⟨{ d with status := 1 }, consumed_mem s.decisions decId d hd hid, by simp [hid], rfl⟩
  | _ => exact absurd rfl heff

/-- **P1 — authorization soundness from the checker.**  A commit that changes
    the ledger had an accepted certificate for a valid policy state: `Valid`
    comes from `check_sound` (P-SOUND), not from a hypothesis. -/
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

/-! ## Fact extraction and derivation inversion -/

theorem maker_mem_facts (s : State) (env : Env) (m r : Nat)
    (h : ("maker", [m, r]) ∈ facts s env) :
    ∃ a ∈ s.approvals, a.role = 0 ∧ a.subject = m ∧ a.envDigest = env.digest ∧ r = env.requestId := by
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
    ∃ a ∈ s.approvals, a.role = 1 ∧ a.subject = c ∧ a.envDigest = env.digest ∧ r = env.requestId := by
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

theorem no_rule_head (p : String)
    (hp : p ≠ "permit") (hp' : p ≠ "forbid") :
    ∀ r ∈ (snapshot s env).rules, r.head.pred ≠ p := by
  intro r hr
  simp only [snapshot, rules, List.mem_cons, List.mem_singleton] at hr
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
                 Derives (snapshot s env) ("distinct", [m, c]) := by
  rcases derives_cases (snapshot s env) ("permit", [rid]) h with hmem | ⟨r, hr, σ, ha, hb⟩
  · exact absurd hmem (permit_not_mem_facts s env [rid])
  · simp only [snapshot, rules, List.mem_cons, List.mem_singleton] at hr
    rcases hr with rfl | rfl | rfl | hnil
    · have hσ0 : σ 0 = rid := by
        have := congrArg (fun a : GAtom => a.2) ha
        simpa [permitRule, Atom.ground, Term.ground] using this.symm
      refine ⟨σ 1, σ 2, ?_, ?_, ?_⟩
      · have := hb ⟨"maker", [Term.var 1, Term.var 0]⟩ (by simp [permitRule])
        simpa [Atom.ground, Term.ground, hσ0] using this
      · have := hb ⟨"checker", [Term.var 2, Term.var 0]⟩ (by simp [permitRule])
        simpa [Atom.ground, Term.ground, hσ0] using this
      · have := hb ⟨"distinct", [Term.var 1, Term.var 2]⟩ (by simp [permitRule])
        simpa [Atom.ground, Term.ground] using this
    · simp [forbidBlockedRule, Atom.ground] at ha
    · simp [forbidLimitRule, Atom.ground] at ha
    · simp at hnil


/-- **P2a — separation of duties.**  A commit that changes the ledger was
    authorised by two approvals for the same envelope digest, from two distinct
    subjects, one maker and one checker. -/
theorem P2a_separation_of_duties (s s' : State) (env : Env) (cert : Cert) (decId : Nat)
    (h : Step s (.commit env cert decId) s') (heff : Effect s s') :
    ∃ a b : Approval, a ∈ s.approvals ∧ b ∈ s.approvals ∧
      a.envDigest = env.digest ∧ b.envDigest = env.digest ∧
      a.role = 0 ∧ b.role = 1 ∧ a.subject ≠ b.subject := by
  cases h with
  | commit env cert decId d hd hid hstat hdig hunused hacc =>
      have hvalid : Valid s env := accepts_valid s env cert hacc
      obtain ⟨m, c, hm, hc, hdist⟩ := permit_derivation s env env.requestId hvalid.1
      have hm' : ("maker", [m, env.requestId]) ∈ facts s env :=
        derives_is_fact (snapshot s env) _ hm (no_rule_head "maker" (by decide) (by decide))
      have hc' : ("checker", [c, env.requestId]) ∈ facts s env :=
        derives_is_fact (snapshot s env) _ hc (no_rule_head "checker" (by decide) (by decide))
      have hd' : ("distinct", [m, c]) ∈ facts s env :=
        derives_is_fact (snapshot s env) _ hdist (no_rule_head "distinct" (by decide) (by decide))
      obtain ⟨a, ha, harole, hasubj, hadig, _⟩ := maker_mem_facts s env m env.requestId hm'
      obtain ⟨b, hb, hbrole, hbsubj, hbdig, _⟩ := checker_mem_facts s env c env.requestId hc'
      have hne : m ≠ c := distinct_mem_facts s env m c hd'
      refine ⟨a, b, ha, hb, hadig, hbdig, harole, hbrole, ?_⟩
      rw [hasubj, hbsubj]
      exact hne

/-! ## P8 — review-to-sign binding over reachable states -/

def InitState : State :=
  { ledger := [], ledgerDec := [], consumed := [], decisions := [], reviews := [],
    approvals := [], enrolments := [], policyVersion := 0, stateVersion := 0, clock := 0 }

inductive Reachable : State → Prop where
  | init : Reachable InitState
  | step {s s' : State} {a : Action} : Reachable s → Step s a s' → Reachable s'

/-- Every approval in the state carries a review record with the same
    challenge, subject, envelope digest and view digest, confirmed and used. -/
def ReviewBound (s : State) : Prop :=
  ∀ a ∈ s.approvals, ∃ r ∈ s.reviews, r.challenge = a.challenge ∧ r.subject = a.subject ∧
      r.envDigest = a.envDigest ∧ r.viewDigest = a.viewDigest ∧ r.confirmed = true ∧ r.used = true

theorem markUsed_mem (revs : List Review) (challenge : Nat) (r : Review) (hr : r ∈ revs) :
    (if r.challenge = challenge then { r with used := true } else r) ∈ markUsed revs challenge := by
  unfold markUsed
  exact List.mem_map.mpr ⟨r, hr, rfl⟩

theorem confirmRec_mem (revs : List Review) (challenge : Nat) (r : Review) (hr : r ∈ revs) :
    (if r.challenge = challenge then { r with confirmed := true } else r) ∈ confirmRec revs challenge := by
  unfold confirmRec
  exact List.mem_map.mpr ⟨r, hr, rfl⟩

/-- **P8 — what you see is what you sign.**  In every reachable state, each
    approval is backed by a review record for the same challenge, subject,
    envelope digest and view digest, confirmed and used exactly once. -/
theorem P8_review_binding : ∀ s, Reachable s → ReviewBound s := by
  intro s h
  induction h with
  | init =>
      intro a ha
      simp [InitState] at ha
  | step hreach hstep ih =>
      cases hstep with
      | enrol subject role => intro a ha; exact ih a ha
      | deactivate subject => intro a ha; exact ih a ha
      | review subject challenge env =>
          intro a ha
          obtain ⟨r0, hr0, h1, h2, h3, h4, h5, h6⟩ := ih a ha
          exact ⟨r0, List.mem_cons_of_mem _ hr0, h1, h2, h3, h4, h5, h6⟩
      | confirm subject challenge r hrev hchal hsubj hconf =>
          intro a ha
          obtain ⟨r0, hr0, h1, h2, h3, h4, h5, h6⟩ := ih a ha
          refine ⟨(if r0.challenge = challenge then { r0 with confirmed := true } else r0),
                  confirmRec_mem _ challenge r0 hr0, ?_⟩
          by_cases hc : r0.challenge = challenge
          · simp only [if_pos hc]
            subst hc
            simp_all
          · simp only [if_neg hc]
            exact ⟨h1, h2, h3, h4, h5, h6⟩
      | sign subject challenge env r e hrev hchal hsubj hconf hused hdig hview henrol esubj eactive =>
          intro a ha
          rcases List.mem_cons.mp ha with rfl | ha'
          · refine ⟨(if r.challenge = challenge then { r with used := true } else r),
                    markUsed_mem _ challenge r hrev, ?_⟩
            simp [hchal, hsubj, hdig, hview, hconf]
          · obtain ⟨r0, hr0, h1, h2, h3, h4, h5, h6⟩ := ih a ha'
            refine ⟨(if r0.challenge = challenge then { r0 with used := true } else r0),
                    markUsed_mem _ challenge r0 hr0, ?_⟩
            by_cases hc : r0.challenge = challenge
            · simp only [if_pos hc]
              subst hc
              simp_all
            · simp only [if_neg hc]
              exact ⟨h1, h2, h3, h4, h5, h6⟩
      | validate env cert decId hacc => intro a ha; exact ih a ha
      | commit env cert decId d hd hid hstat hdig hunused hacc => intro a ha; exact ih a ha
      | revoke => intro a ha; exact ih a ha
      | recover => intro a ha; exact ih a ha
      | bypass env => intro a ha; exact ih a ha


/-! ## P7 — a reachable lawful release -/

theorem no_forbid_of_no_facts (s : State) (env : Env) (rid : Nat)
    (h1 : ("blocked_recipient", [rid]) ∉ facts s env)
    (h2 : ("over_limit", [rid]) ∉ facts s env)
    (h3 : ("forbid", [rid]) ∉ facts s env) :
    ¬ Derives (snapshot s env) ("forbid", [rid]) := by
  intro h
  rcases derives_cases (snapshot s env) ("forbid", [rid]) h with hmem | ⟨r, hr, σ, ha, hb⟩
  · exact h3 hmem
  · simp only [snapshot, rules, List.mem_cons, List.mem_singleton] at hr
    rcases hr with rfl | rfl | rfl | hnil
    · simp [permitRule, Atom.ground] at ha
    · have hbody := hb ⟨"blocked_recipient", [Term.var 0]⟩ (by simp [forbidBlockedRule])
      have hσ : σ 0 = rid := by
        have := congrArg (fun a : GAtom => a.2) ha
        simpa [forbidBlockedRule, Atom.ground, Term.ground] using this.symm
      have hmem' : ("blocked_recipient", [σ 0]) ∈ facts s env :=
        derives_is_fact (snapshot s env) _ hbody (no_rule_head "blocked_recipient" (by decide) (by decide))
      rw [hσ] at hmem'
      exact h1 hmem'
    · have hbody := hb ⟨"over_limit", [Term.var 0]⟩ (by simp [forbidLimitRule])
      have hσ : σ 0 = rid := by
        have := congrArg (fun a : GAtom => a.2) ha
        simpa [forbidLimitRule, Atom.ground, Term.ground] using this.symm
      have hmem' : ("over_limit", [σ 0]) ∈ facts s env :=
        derives_is_fact (snapshot s env) _ hbody (no_rule_head "over_limit" (by decide) (by decide))
      rw [hσ] at hmem'
      exact h2 hmem'
    · simp at hnil

def env0 : Env :=
  { requestId := 1, digest := 7, viewDigest := 9, action := 0, amount := 100,
    beneficiary := 2, policyVersion := 0, stateVersion := 0, expiry := 10 }

def subst0 : Subst := fun v => match v with
  | 0 => 1 | 1 => 1 | 2 => 2 | 3 => 0 | 4 => 0 | _ => 0

def cert0 : Cert :=
  [ ⟨("release", [1]), Just.fact⟩, ⟨("maker", [1, 1]), Just.fact⟩,
    ⟨("checker", [2, 1]), Just.fact⟩, ⟨("distinct", [1, 2]), Just.fact⟩,
    ⟨("active", [1]), Just.fact⟩, ⟨("active", [2]), Just.fact⟩,
    ⟨("fresh", [1]), Just.fact⟩, ⟨("unused", [1]), Just.fact⟩,
    ⟨("current_policy", [1, 0]), Just.fact⟩, ⟨("current_state", [1, 0]), Just.fact⟩,
    ⟨("permit", [1]), Just.rule 0 subst0⟩ ]

def s1 : State := { InitState with enrolments := ([⟨1, 0, true⟩] : List Enrolment) }
def s2 : State := { s1 with enrolments := (⟨2, 1, true⟩ : Enrolment) :: s1.enrolments }
def s3 : State := { s2 with reviews := ([⟨11, 1, 7, 9, false, false⟩] : List Review) }
def s4 : State := { s3 with reviews := confirmRec s3.reviews 11 }
def s5 : State := { s4 with reviews := markUsed s4.reviews 11,
                             approvals := ([⟨1, 0, 7, 9, 11⟩] : List Approval) }
def s6 : State := { s5 with reviews := (⟨22, 2, 7, 9, false, false⟩ : Review) :: s5.reviews }
def s7 : State := { s6 with reviews := confirmRec s6.reviews 22 }
def s8 : State := { s7 with reviews := markUsed s7.reviews 22,
                             approvals := (⟨2, 1, 7, 9, 22⟩ : Approval) :: s7.approvals }
def s9 : State := { s8 with decisions := ([⟨100, 7, 1, 0⟩] : List Decision) }
def s10 : State := { s9 with ledger := s9.ledger ++ [1], ledgerDec := s9.ledgerDec ++ [100],
                              consumed := 1 :: s9.consumed, decisions := consume s9.decisions 100,
                              stateVersion := s9.stateVersion + 1 }

theorem reach1 : Reachable s1 := Reachable.step Reachable.init (Step.enrol InitState 1 0)
theorem reach2 : Reachable s2 := Reachable.step reach1 (Step.enrol s1 2 1)
theorem reach3 : Reachable s3 := Reachable.step reach2 (Step.review s2 1 11 env0)
theorem reach4 : Reachable s4 := Reachable.step reach3
  (Step.confirm s3 1 11 ⟨11, 1, 7, 9, false, false⟩ (by decide) (by decide) (by decide) (by decide))
theorem reach5 : Reachable s5 := Reachable.step reach4
  (Step.sign s4 1 11 env0 ⟨11, 1, 7, 9, true, false⟩ ⟨1, 0, true⟩
    (by decide) (by decide) (by decide) (by decide) (by decide) (by decide) (by decide)
    (by decide) (by decide) (by decide))
theorem reach6 : Reachable s6 := Reachable.step reach5 (Step.review s5 2 22 env0)
theorem reach7 : Reachable s7 := Reachable.step reach6
  (Step.confirm s6 2 22 ⟨22, 2, 7, 9, false, false⟩ (by decide) (by decide) (by decide) (by decide))
theorem reach8 : Reachable s8 := Reachable.step reach7
  (Step.sign s7 2 22 env0 ⟨22, 2, 7, 9, true, false⟩ ⟨2, 1, true⟩
    (by decide) (by decide) (by decide) (by decide) (by decide) (by decide) (by decide)
    (by decide) (by decide) (by decide))

def acc0 : List GAtom := [("permit", [1]), ("current_state", [1, 0]), ("current_policy", [1, 0]), ("unused", [1]), ("fresh", [1]), ("active", [2]), ("active", [1]), ("distinct", [1, 2]), ("checker", [2, 1]), ("maker", [1, 1]), ("release", [1]), ("release", [1]), ("checker", [2, 1]), ("maker", [1, 1]), ("active", [2]), ("active", [1]), ("distinct", [2, 1]), ("distinct", [1, 2]), ("current_policy", [1, 0]), ("current_state", [1, 0]), ("unused", [1]), ("fresh", [1])]

theorem accepts8 : Accepts s8 env0 cert0 := by
  constructor
  · exact ⟨acc0, by decide, by decide⟩
  · exact no_forbid_of_no_facts s8 env0 1 (by decide) (by decide) (by decide)

theorem reach9 : Reachable s9 := Reachable.step reach8 (Step.validate s8 env0 cert0 100 accepts8)

theorem accepts9 : Accepts s9 env0 cert0 := by
  constructor
  · exact ⟨acc0, by decide, by decide⟩
  · exact no_forbid_of_no_facts s9 env0 1 (by decide) (by decide) (by decide)

theorem reach10 : Reachable s10 := Reachable.step reach9
  (Step.commit s9 env0 cert0 100 ⟨100, 7, 1, 0⟩ (by decide) (by decide) (by decide) (by decide) (by decide) accepts9)

/-- **P7 — non-vacuity.**  A lawful release is reachable: two distinct enrolled
    subjects reviewed, confirmed and signed the same envelope, the checker
    accepted a certificate, and the ledger contains the release. -/
theorem P7_lawful_release : ∃ s, Reachable s ∧ s.ledger = [1] :=
  ⟨s10, reach10, rfl⟩


#print axioms P0_complete_mediation
#print axioms P1_authorization_soundness
#print axioms no_effect_without_commit
#print axioms P2a_separation_of_duties
#print axioms P8_review_binding
#print axioms P7_lawful_release

end AXIOM.State
