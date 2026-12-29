---- MODULE AxiomRecovery_TTrace_1798566369 ----
EXTENDS Sequences, TLCExt, Toolbox, Naturals, TLC, AxiomRecovery

_expression ==
    LET AxiomRecovery_TEExpression == INSTANCE AxiomRecovery_TEExpression
    IN AxiomRecovery_TEExpression!expression
----

_trace ==
    LET AxiomRecovery_TETrace == INSTANCE AxiomRecovery_TETrace
    IN AxiomRecovery_TETrace!trace
----

_inv ==
    ~(
        TLCGet("level") = Len(_TETrace)
        /\
        consumed = ({})
        /\
        ledgerD = (<<0, 0>>)
        /\
        ledger = (<<1, 1>>)
        /\
        pv = (0)
        /\
        pending = ({})
        /\
        crashed = (FALSE)
        /\
        used = ({})
        /\
        written = ({<<1, 0, 0>>})
        /\
        ledgerP = (<<0, 0>>)
        /\
        issued = ({<<1, 0, 0>>})
        /\
        n = (1)
        /\
        ledgerK = (<<0, 0>>)
    )
----

_init ==
    /\ pending = _TETrace[1].pending
    /\ crashed = _TETrace[1].crashed
    /\ consumed = _TETrace[1].consumed
    /\ used = _TETrace[1].used
    /\ n = _TETrace[1].n
    /\ ledgerD = _TETrace[1].ledgerD
    /\ ledgerK = _TETrace[1].ledgerK
    /\ ledger = _TETrace[1].ledger
    /\ pv = _TETrace[1].pv
    /\ written = _TETrace[1].written
    /\ ledgerP = _TETrace[1].ledgerP
    /\ issued = _TETrace[1].issued
----

_next ==
    /\ \E i,j \in DOMAIN _TETrace:
        /\ \/ /\ j = i + 1
              /\ i = TLCGet("level")
        /\ pending  = _TETrace[i].pending
        /\ pending' = _TETrace[j].pending
        /\ crashed  = _TETrace[i].crashed
        /\ crashed' = _TETrace[j].crashed
        /\ consumed  = _TETrace[i].consumed
        /\ consumed' = _TETrace[j].consumed
        /\ used  = _TETrace[i].used
        /\ used' = _TETrace[j].used
        /\ n  = _TETrace[i].n
        /\ n' = _TETrace[j].n
        /\ ledgerD  = _TETrace[i].ledgerD
        /\ ledgerD' = _TETrace[j].ledgerD
        /\ ledgerK  = _TETrace[i].ledgerK
        /\ ledgerK' = _TETrace[j].ledgerK
        /\ ledger  = _TETrace[i].ledger
        /\ ledger' = _TETrace[j].ledger
        /\ pv  = _TETrace[i].pv
        /\ pv' = _TETrace[j].pv
        /\ written  = _TETrace[i].written
        /\ written' = _TETrace[j].written
        /\ ledgerP  = _TETrace[i].ledgerP
        /\ ledgerP' = _TETrace[j].ledgerP
        /\ issued  = _TETrace[i].issued
        /\ issued' = _TETrace[j].issued

\* Uncomment the ASSUME below to write the states of the error trace
\* to the given file in Json format. Note that you can pass any tuple
\* to `JsonSerialize`. For example, a sub-sequence of _TETrace.
    \* ASSUME
    \*     LET J == INSTANCE Json
    \*         IN J!JsonSerialize("AxiomRecovery_TTrace_1798566369.json", _TETrace)

=============================================================================

 Note that you can extract this module `AxiomRecovery_TEExpression`
  to a dedicated file to reuse `expression` (the module in the 
  dedicated `AxiomRecovery_TEExpression.tla` file takes precedence 
  over the module `AxiomRecovery_TEExpression` below).

---- MODULE AxiomRecovery_TEExpression ----
EXTENDS Sequences, TLCExt, Toolbox, Naturals, TLC, AxiomRecovery

expression == 
    [
        \* To hide variables of the `AxiomRecovery` spec from the error trace,
        \* remove the variables below.  The trace will be written in the order
        \* of the fields of this record.
        pending |-> pending
        ,crashed |-> crashed
        ,consumed |-> consumed
        ,used |-> used
        ,n |-> n
        ,ledgerD |-> ledgerD
        ,ledgerK |-> ledgerK
        ,ledger |-> ledger
        ,pv |-> pv
        ,written |-> written
        ,ledgerP |-> ledgerP
        ,issued |-> issued
        
        \* Put additional constant-, state-, and action-level expressions here:
        \* ,_stateNumber |-> _TEPosition
        \* ,_pendingUnchanged |-> pending = pending'
        
        \* Format the `pending` variable as Json value.
        \* ,_pendingJson |->
        \*     LET J == INSTANCE Json
        \*     IN J!ToJson(pending)
        
        \* Lastly, you may build expressions over arbitrary sets of states by
        \* leveraging the _TETrace operator.  For example, this is how to
        \* count the number of times a spec variable changed up to the current
        \* state in the trace.
        \* ,_pendingModCount |->
        \*     LET F[s \in DOMAIN _TETrace] ==
        \*         IF s = 1 THEN 0
        \*         ELSE IF _TETrace[s].pending # _TETrace[s-1].pending
        \*             THEN 1 + F[s-1] ELSE F[s-1]
        \*     IN F[_TEPosition - 1]
    ]

=============================================================================



Parsing and semantic processing can take forever if the trace below is long.
 In this case, it is advised to uncomment the module below to deserialize the
 trace from a generated binary file.

\*
\*---- MODULE AxiomRecovery_TETrace ----
\*EXTENDS IOUtils, TLC, AxiomRecovery
\*
\*trace == IODeserialize("AxiomRecovery_TTrace_1798566369.bin", TRUE)
\*
\*=============================================================================
\*

---- MODULE AxiomRecovery_TETrace ----
EXTENDS TLC, AxiomRecovery

trace == 
    <<
    ([consumed |-> {},ledgerD |-> <<>>,ledger |-> <<>>,pv |-> 0,pending |-> {},crashed |-> FALSE,used |-> {},written |-> {},ledgerP |-> <<>>,issued |-> {},n |-> 0,ledgerK |-> <<>>]),
    ([consumed |-> {},ledgerD |-> <<>>,ledger |-> <<>>,pv |-> 0,pending |-> {},crashed |-> FALSE,used |-> {},written |-> {},ledgerP |-> <<>>,issued |-> {<<1, 0, 0>>},n |-> 1,ledgerK |-> <<>>]),
    ([consumed |-> {},ledgerD |-> <<>>,ledger |-> <<>>,pv |-> 0,pending |-> {<<1, 0, 0>>},crashed |-> FALSE,used |-> {},written |-> {},ledgerP |-> <<>>,issued |-> {<<1, 0, 0>>},n |-> 1,ledgerK |-> <<>>]),
    ([consumed |-> {},ledgerD |-> <<0>>,ledger |-> <<1>>,pv |-> 0,pending |-> {},crashed |-> FALSE,used |-> {},written |-> {<<1, 0, 0>>},ledgerP |-> <<0>>,issued |-> {<<1, 0, 0>>},n |-> 1,ledgerK |-> <<0>>]),
    ([consumed |-> {},ledgerD |-> <<0>>,ledger |-> <<1>>,pv |-> 0,pending |-> {},crashed |-> TRUE,used |-> {},written |-> {},ledgerP |-> <<0>>,issued |-> {<<1, 0, 0>>},n |-> 1,ledgerK |-> <<0>>]),
    ([consumed |-> {},ledgerD |-> <<0>>,ledger |-> <<1>>,pv |-> 0,pending |-> {},crashed |-> FALSE,used |-> {},written |-> {},ledgerP |-> <<0>>,issued |-> {<<1, 0, 0>>},n |-> 1,ledgerK |-> <<0>>]),
    ([consumed |-> {},ledgerD |-> <<0>>,ledger |-> <<1>>,pv |-> 0,pending |-> {<<1, 0, 0>>},crashed |-> FALSE,used |-> {},written |-> {},ledgerP |-> <<0>>,issued |-> {<<1, 0, 0>>},n |-> 1,ledgerK |-> <<0>>]),
    ([consumed |-> {},ledgerD |-> <<0, 0>>,ledger |-> <<1, 1>>,pv |-> 0,pending |-> {},crashed |-> FALSE,used |-> {},written |-> {<<1, 0, 0>>},ledgerP |-> <<0, 0>>,issued |-> {<<1, 0, 0>>},n |-> 1,ledgerK |-> <<0, 0>>])
    >>
----


=============================================================================

---- CONFIG AxiomRecovery_TTrace_1798566369 ----
CONSTANTS
    Requests = { 1 , 2 }
    MaxPV = 2
    MaxDec = 2
    CheckUnused = TRUE
    CheckAtCommit = TRUE
    AtomicCommit = FALSE
    CheckPending = TRUE
    RecoveryScans = FALSE
    RecoveryForgets = FALSE

INVARIANT
    _inv

CHECK_DEADLOCK
    \* CHECK_DEADLOCK off because of PROPERTY or INVARIANT above.
    FALSE

INIT
    _init

NEXT
    _next

CONSTANT
    _TETrace <- _trace

ALIAS
    _expression
=============================================================================
\* Generated on Tue Dec 29 17:46:10 UTC 2026