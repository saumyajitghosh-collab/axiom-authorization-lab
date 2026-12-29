/-
AXIOM — model revision AX-MDL-0001
Formal model of the D01 policy fragment and the certificate checker soundness
obligation P-SOUND (claim C12).

Scope of this file: the finite, typed, function-free, nonrecursive positive
Datalog fragment described in specifications/POLICY_LOGIC.md, a certificate
format (a finite list of derivation steps in topological order), a checker,
and the theorem that an accepted certificate only ever contains atoms in the
least fixed point of the snapshot.

Out of scope: the deny/forbid evaluation (it is computed independently, not
by certificate), the state machine, P0–P8, and any cryptographic assumption.
No Mathlib. Lean 4.37.1.
-/

namespace AXIOM.Policy

abbrev Val := Nat
abbrev Var := Nat

/-- A ground atom: predicate name and argument values. -/
abbrev GAtom := String × List Val

/-- A term is a constant or a variable. -/
inductive Term where
  | const : Val → Term
  | var   : Var → Term
  deriving DecidableEq, Repr

/-- An atom with possibly non-ground arguments. -/
structure Atom where
  pred : String
  args : List Term
  deriving DecidableEq, Repr

/-- A rule: head and body atoms, function-free. -/
structure Rule where
  head : Atom
  body : List Atom
  deriving Repr

/-- A snapshot: the extensional facts and the rule set, both finite. -/
structure Snapshot where
  facts : List GAtom
  rules : List Rule

/-- A substitution maps variables to values. -/
abbrev Subst := Var → Val

def Term.ground (σ : Subst) : Term → Val
  | .const v => v
  | .var x   => σ x

def Atom.ground (σ : Subst) (a : Atom) : GAtom :=
  (a.pred, a.args.map (Term.ground σ))

/-- The least fixed point of the snapshot: the inductive closure of the
    facts under the rules. Because the rules are nonrecursive in the D01
    fragment this is the ordinary least-fixed-point semantics; the
    definition below does not depend on that restriction. -/
inductive Derives (S : Snapshot) : GAtom → Prop where
  | fact {a : GAtom} : a ∈ S.facts → Derives S a
  | rule {r : Rule} (hr : r ∈ S.rules) (σ : Subst)
      (h : ∀ b ∈ r.body, Derives S (b.ground σ)) :
      Derives S (r.head.ground σ)

/-- A derivation step: a claim and its justification. -/
inductive Just where
  | fact : Just
  | rule : Nat → Subst → Just

structure Entry where
  atom : GAtom
  just : Just

/-- A certificate is a list of entries in topological order: a `rule` entry
    may only cite atoms already in the accumulator. -/
abbrev Cert := List Entry

/-- Check one entry against the accumulator of atoms known so far. -/
def checkEntry (S : Snapshot) (acc : List GAtom) (e : Entry) : Option (List GAtom) :=
  match e.just with
  | .fact =>
      if e.atom ∈ S.facts then some (e.atom :: acc) else none
  | .rule i σ =>
      match S.rules[i]? with
      | none => none
      | some r =>
          if e.atom = r.head.ground σ ∧ ∀ b ∈ r.body, b.ground σ ∈ acc
          then some (e.atom :: acc) else none

/-- Fold the checker over the certificate. -/
def checkFrom (S : Snapshot) (acc : List GAtom) : Cert → Option (List GAtom)
  | [] => some acc
  | e :: es =>
      match checkEntry S acc e with
      | none => none
      | some acc' => checkFrom S acc' es

/-- The checker as specified: the accumulator starts with the snapshot facts. -/
def check (S : Snapshot) (c : Cert) : Option (List GAtom) :=
  checkFrom S S.facts c

/-- The goal is accepted if it appears among the derived atoms. -/
def checkPermit (S : Snapshot) (c : Cert) (goal : GAtom) : Bool :=
  match check S c with
  | some acc => decide (goal ∈ acc)
  | none => false

/-- A rule at an index is a member of the rule list. -/
theorem mem_of_getElem? {α : Type} {l : List α} {i : Nat} {a : α}
    (h : l[i]? = some a) : a ∈ l := by
  induction l generalizing i with
  | nil => simp at h
  | cons x xs ih =>
      cases i with
      | zero =>
          simp at h
          subst h
          exact List.mem_cons_self
      | succ j =>
          simp at h
          exact List.mem_cons_of_mem x (ih h)

/-- A single accepted entry only adds derivable atoms. -/
theorem checkEntry_sound (S : Snapshot) (acc acc' : List GAtom) (e : Entry)
    (h : checkEntry S acc e = some acc')
    (hacc : ∀ a ∈ acc, Derives S a) :
    ∀ a ∈ acc', Derives S a := by
  cases e with
  | mk atom just =>
    cases just with
    | fact =>
        simp only [checkEntry] at h
        split at h
        · rename_i hmem
          cases h
          intro a ha
          rcases List.mem_cons.mp ha with rfl | h'
          · exact Derives.fact hmem
          · exact hacc a h'
        · simp at h
    | rule i σ =>
        simp only [checkEntry] at h
        cases hri : S.rules[i]? with
        | none => simp [hri] at h
        | some r =>
            simp only [hri] at h
            split at h
            · rename_i hcond
              cases h
              intro a ha
              rcases List.mem_cons.mp ha with rfl | h'
              · rw [hcond.1]
                exact Derives.rule (mem_of_getElem? hri) σ (fun b hb => hacc (b.ground σ) (hcond.2 b hb))
              · exact hacc a h'
            · simp at h

/-- The checker is sound: every atom in an accepted accumulator is derivable. -/
theorem checkFrom_sound (S : Snapshot) (c : Cert) :
    ∀ (acc acc' : List GAtom), checkFrom S acc c = some acc' →
      (∀ a ∈ acc, Derives S a) → ∀ a ∈ acc', Derives S a := by
  induction c with
  | nil =>
      intro acc acc' h hacc
      simp only [checkFrom, Option.some.injEq] at h
      subst h
      exact hacc
  | cons e es ih =>
      intro acc acc' h hacc
      simp only [checkFrom] at h
      cases hc : checkEntry S acc e with
      | none => simp [hc] at h
      | some acc1 =>
          simp only [hc] at h
          exact ih acc1 acc' h (checkEntry_sound S acc acc1 e hc hacc)

/-- P-SOUND: if `check` accepts a certificate, every atom it contains is in
    the least fixed point of the snapshot. -/
theorem check_sound (S : Snapshot) (c : Cert) (acc' : List GAtom)
    (h : check S c = some acc') : ∀ a ∈ acc', Derives S a := by
  apply checkFrom_sound S c S.facts acc' h
  intro a ha
  exact Derives.fact ha

/-- P-SOUND, stated for the decision function: an accepted goal is derivable. -/
theorem checkPermit_sound (S : Snapshot) (c : Cert) (goal : GAtom)
    (h : checkPermit S c goal = true) : Derives S goal := by
  unfold checkPermit at h
  cases hc : check S c with
  | none => simp [hc] at h
  | some acc =>
      simp only [hc] at h
      have hmem : goal ∈ acc := of_decide_eq_true h
      exact check_sound S c acc hc goal hmem

/-! ## Non-vacuity: a small concrete snapshot and an accepted certificate -/

def exampleSnapshot : Snapshot :=
  { facts := [("release", [7]), ("approved", [7])]
    rules := [ { head := ⟨"permit", [Term.var 0]⟩
                 body := [ ⟨"release", [Term.var 0]⟩
                         , ⟨"approved", [Term.var 0]⟩ ] } ] }

def exampleCert : Cert :=
  [ { atom := ("release", [7]), just := .fact }
  , { atom := ("approved", [7]), just := .fact }
  , { atom := ("permit", [7]), just := .rule 0 (fun _ => 7) } ]

/-- The checker accepts the lawful certificate and the goal is in the closure. -/
example : checkPermit exampleSnapshot exampleCert ("permit", [7]) = true := by decide

/-- A certificate whose rule claim is not the instantiated rule head is rejected. -/
def badCert : Cert :=
  [ { atom := ("permit", [8]), just := .rule 0 (fun _ => 7) } ]

example : checkPermit exampleSnapshot badCert ("permit", [8]) = false := by decide

/-- A certificate that cites a rule index that does not exist is rejected. -/
def badCert2 : Cert :=
  [ { atom := ("permit", [7]), just := .rule 99 (fun _ => 7) } ]

example : checkPermit exampleSnapshot badCert2 ("permit", [7]) = false := by decide

#check @check_sound
#print axioms check_sound
#print axioms checkPermit_sound

end AXIOM.Policy
