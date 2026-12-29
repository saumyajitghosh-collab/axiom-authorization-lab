--------------------------- MODULE AxiomRecovery ---------------------------
(***************************************************************************)
(* AXIOM — model revision AX-MDL-0008 (v1.2).                               *)
(*                                                                         *)
(* Durable recovery and concurrent retry safety.  Baseline: the v1.1 Lean   *)
(* model (AX-MDL-0007).  Bounded TLA+ model for:                            *)
(*   P3   replay safety: at most one release per request id, including      *)
(*        after a crash and after a concurrent retry.                       *)
(*   P4   freshness: the decision's policy version equals the policy        *)
(*        version in force at commit.                                       *)
(*   P0a  every release used an issued decision.                            *)
(*                                                                         *)
(* A commit can be atomic (one step: check + ledger append + consumed mark) *)
(* or split (check, ledger append, consumed mark as three steps).  A crash  *)
(* loses the volatile state (pending, written); the durable state (ledger,  *)
(* consumed, used, issued, pv) survives.  On recovery the monitor rebuilds  *)
(* `consumed` from the ledger (RecoveryScans) unless that guard is removed. *)
(*                                                                         *)
(* The guards are CONSTANTS: the same spec runs guarded (no violation) or   *)
(* with a guard removed (a counterexample trace).  Bounded model checking:  *)
(* a pass says nothing beyond the bounds.                                   *)
(***************************************************************************)

EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS Requests,          \* finite set of request ids, e.g. {1, 2}
          MaxPV,             \* bound on the policy version counter
          MaxDec,            \* bound on the number of decisions issued
          CheckUnused,       \* TRUE = commit refuses an already consumed request id
          CheckAtCommit,     \* TRUE = commit requires decision's policy version = current
          AtomicCommit,      \* TRUE = check + ledger append + consumed mark in one step
          CheckPending,      \* TRUE = refuse to begin a commit while one is in flight for r
          RecoveryScans,     \* TRUE = recovery rebuilds consumed from the ledger
          RecoveryForgets    \* TRUE = recovery restarts with an empty consumed set

VARIABLES ledger,    \* sequence of released request ids (durable)
          ledgerP,   \* policy version in force at each commit (durable)
          ledgerD,   \* policy version recorded in the decision used (durable)
          ledgerK,   \* decision serial number used (durable)
          issued,    \* set of decisions <<request, policyVersion, serial>> (durable)
          used,      \* decisions already consumed by a commit (durable)
          consumed,  \* request ids already released (durable)
          pv,        \* current policy version (durable)
          n,         \* serial number of the next decision (durable)
          pending,   \* checked but not yet written (volatile)
          written,   \* ledger written but not yet marked consumed (volatile)
          crashed    \* monitor is down

vars == <<ledger, ledgerP, ledgerD, ledgerK, issued, used, consumed, pv, n,
          pending, written, crashed>>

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
  /\ pending = {}
  /\ written = {}
  /\ crashed = FALSE

\* T04 Validate: issue a decision for request r at the current policy version.
Validate(r) ==
  /\ ~crashed
  /\ r \in Requests
  /\ r \notin consumed
  /\ n < MaxDec
  /\ issued' = issued \cup {<<r, pv, n>>}
  /\ n' = n + 1
  /\ UNCHANGED <<ledger, ledgerP, ledgerD, ledgerK, used, consumed, pv,
                 pending, written, crashed>>

\* T05 Commit (atomic): the check and both durable writes in one step.
Commit(r, p, k) ==
  /\ ~crashed
  /\ AtomicCommit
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
  /\ UNCHANGED <<issued, pv, n, pending, written, crashed>>

\* T05a Split commit, step 1: the check only.  A concurrent retry can pass
\* this check twice, because nothing durable changed yet.
BeginCommit(r, p, k) ==
  /\ ~crashed
  /\ ~AtomicCommit
  /\ <<r, p, k>> \in issued
  /\ <<r, p, k>> \notin used
  /\ <<r, p, k>> \notin pending
  /\ (CheckUnused => r \notin consumed)
  /\ (CheckAtCommit => p = pv)
  /\ (CheckPending => \A q \in Requests, pp \in 0..MaxPV, kk \in 0..MaxDec :
         (<<q, pp, kk>> \in pending \/ <<q, pp, kk>> \in written) => q # r)
  /\ pending' = pending \cup {<<r, p, k>>}
  /\ UNCHANGED <<ledger, ledgerP, ledgerD, ledgerK, issued, used, consumed,
                 pv, n, written, crashed>>

\* T05b Split commit, step 2: the ledger append (durable write 1).
WriteLedger(r, p, k) ==
  /\ ~crashed
  /\ ~AtomicCommit
  /\ <<r, p, k>> \in pending
  /\ ledger'  = Append(ledger, r)
  /\ ledgerP' = Append(ledgerP, pv)
  /\ ledgerD' = Append(ledgerD, p)
  /\ ledgerK' = Append(ledgerK, k)
  /\ pending' = pending \ {<<r, p, k>>}
  /\ written' = written \cup {<<r, p, k>>}
  /\ UNCHANGED <<issued, used, consumed, pv, n, crashed>>

\* T05c Split commit, step 3: the consumed mark (durable write 2).
MarkConsumed(r, p, k) ==
  /\ ~crashed
  /\ ~AtomicCommit
  /\ <<r, p, k>> \in written
  /\ used'     = used \cup {<<r, p, k>>}
  /\ consumed' = consumed \cup {r}
  /\ written'  = written \ {<<r, p, k>>}
  /\ UNCHANGED <<ledger, ledgerP, ledgerD, ledgerK, issued, pv, n,
                 pending, crashed>>

\* T08 UpdatePolicy: bump the policy version (bounded).
Revoke ==
  /\ ~crashed
  /\ pv < MaxPV
  /\ pv' = pv + 1
  /\ UNCHANGED <<ledger, ledgerP, ledgerD, ledgerK, issued, used, consumed,
                 n, pending, written, crashed>>

\* T16 Crash: the volatile state is lost; the durable state survives.
Crash ==
  /\ ~crashed
  /\ crashed' = TRUE
  /\ pending' = {}
  /\ written' = {}
  /\ UNCHANGED <<ledger, ledgerP, ledgerD, ledgerK, issued, used, consumed, pv, n>>

\* T17 Recover: the monitor restarts from the durable state.
\* RecoveryScans rebuilds `consumed` from the ledger; RecoveryForgets drops it.
Recover ==
  /\ crashed
  /\ crashed' = FALSE
  /\ consumed' =
       IF RecoveryForgets
         THEN (IF RecoveryScans THEN { ledger[i] : i \in 1..Len(ledger) } ELSE {})
         ELSE (IF RecoveryScans
                 THEN consumed \cup { ledger[i] : i \in 1..Len(ledger) }
                 ELSE consumed)
  /\ UNCHANGED <<ledger, ledgerP, ledgerD, ledgerK, issued, used, pv, n,
                 pending, written>>

\* T13 Reject / no-op: a denied attempt leaves the state unchanged.
Skip == UNCHANGED vars

Next ==
  \/ \E r \in Requests : Validate(r)
  \/ \E r \in Requests, p \in 0..MaxPV, k \in 0..MaxDec : Commit(r, p, k)
  \/ \E r \in Requests, p \in 0..MaxPV, k \in 0..MaxDec : BeginCommit(r, p, k)
  \/ \E r \in Requests, p \in 0..MaxPV, k \in 0..MaxDec : WriteLedger(r, p, k)
  \/ \E r \in Requests, p \in 0..MaxPV, k \in 0..MaxDec : MarkConsumed(r, p, k)
  \/ Revoke
  \/ Crash
  \/ Recover
  \/ Skip

Spec == Init /\ [][Next]_vars /\ WF_vars(Next)

\* ---- the properties ------------------------------------------------------
P3 == \A i, j \in 1..Len(ledger) : i < j => ledger[i] # ledger[j]

P4 == \A i \in 1..Len(ledger) : ledgerD[i] = ledgerP[i]

P0a == \A i \in 1..Len(ledger) : <<ledger[i], ledgerD[i], ledgerK[i]>> \in issued

=============================================================================
