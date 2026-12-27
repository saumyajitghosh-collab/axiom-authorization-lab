--------------------------- MODULE AxiomRelease ---------------------------
(***************************************************************************)
(* AXIOM — model revision AX-MDL-0003 (v0.7).                               *)
(*                                                                         *)
(* A bounded TLA+ model of the release state machine for:                   *)
(*   P3  replay safety: at most one release per request id.                 *)
(*   P4  freshness: a release only uses a decision whose policy version     *)
(*       equals the current policy version at commit.                       *)
(*   P0a a support invariant: every release uses an issued decision.        *)
(*                                                                         *)
(* Two guards are CONSTANTS, so the same spec runs with the guard present   *)
(* (expected: no violation) or removed (expected: a counterexample trace).  *)
(* This is bounded model checking: a pass says nothing beyond the bounds.   *)
(***************************************************************************)

EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS Requests,          \* finite set of request ids, e.g. {1, 2}
          MaxPV,             \* bound on the policy version counter
          MaxDec,            \* bound on the number of decisions issued
          CheckUnused,       \* TRUE = commit refuses an already consumed request id
          CheckAtCommit      \* TRUE = commit requires the decision's policy version = current

VARIABLES ledger,    \* sequence of released request ids
          ledgerP,   \* policy version in force at each commit
          ledgerD,   \* policy version recorded in the decision used for each commit
          ledgerK,   \* decision serial number used for each commit
          issued,    \* set of decisions <<request, policyVersionAtValidate, serial>>
          used,      \* decisions already consumed by a commit
          consumed,  \* request ids already released
          pv,        \* current policy version
          n          \* serial number of the next decision

vars == <<ledger, ledgerP, ledgerD, ledgerK, issued, used, consumed, pv, n>>

Init ==
  /\ ledger  = <<>>
  /\ ledgerP = <<>>
  /\ ledgerD = <<>>
  /\ ledgerK = <<>>
  /\ issued  = {}
  /\ used    = {}
  /\ consumed = {}
  /\ pv = 0
  /\ n = 0

\* T04 Validate: issue a decision for request r at the current policy version.
Validate(r) ==
  /\ r \in Requests
  /\ r \notin consumed
  /\ n < MaxDec
  /\ issued' = issued \cup {<<r, pv, n>>}
  /\ n' = n + 1
  /\ UNCHANGED <<ledger, ledgerP, ledgerD, ledgerK, used, consumed, pv>>

\* T05 Commit: consume a decision and write the ledger.
Commit(r, p, k) ==
  /\ <<r, p, k>> \in issued
  /\ <<r, p, k>> \notin used
  /\ (CheckUnused => r \notin consumed)
  /\ (CheckAtCommit => p = pv)
  /\ ledger'  = Append(ledger, r)
  /\ ledgerP' = Append(ledgerP, pv)
  /\ ledgerD' = Append(ledgerD, p)
  /\ ledgerK' = Append(ledgerK, k)
  /\ used'     = used \cup {<<r, p, k>>}
  /\ consumed' = consumed \cup {r}
  /\ UNCHANGED <<issued, pv, n>>

\* T08 UpdatePolicy: bump the policy version (bounded).
Revoke ==
  /\ pv < MaxPV
  /\ pv' = pv + 1
  /\ UNCHANGED <<ledger, ledgerP, ledgerD, ledgerK, issued, used, consumed, n>>

\* T13 Reject / no-op: a denied attempt leaves the state unchanged.
Skip == UNCHANGED vars

Next ==
  \/ \E r \in Requests : Validate(r)
  \/ \E r \in Requests, p \in 0..MaxPV, k \in 0..MaxDec : Commit(r, p, k)
  \/ Revoke
  \/ Skip

Spec == Init /\ [][Next]_vars /\ WF_vars(Next)

\* ---- the properties ------------------------------------------------------
P3 == \A i, j \in 1..Len(ledger) : i < j => ledger[i] # ledger[j]

P4 == \A i \in 1..Len(ledger) : ledgerD[i] = ledgerP[i]

P0a == \A i \in 1..Len(ledger) : <<ledger[i], ledgerD[i], ledgerK[i]>> \in issued

=============================================================================
