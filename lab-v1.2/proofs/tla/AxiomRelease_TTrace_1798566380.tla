---- MODULE AxiomRelease_TTrace_1798566380 ----
EXTENDS Sequences, TLCExt, AxiomRelease, Toolbox, Naturals, TLC

_expression ==
    LET AxiomRelease_TEExpression == INSTANCE AxiomRelease_TEExpression
    IN AxiomRelease_TEExpression!expression
----

_trace ==
    LET AxiomRelease_TETrace == INSTANCE AxiomRelease_TETrace
    IN AxiomRelease_TETrace!trace
----

_inv ==
    ~(
        TLCGet("level") = Len(_TETrace)
        /\
        consumed = ({1})
        /\
        ledgerD = (<<0, 0>>)
        /\
        ledger = (<<1, 1>>)
        /\
        pv = (0)
        /\
        used = ({<<1, 0, 0>>, <<1, 0, 1>>})
        /\
        ledgerP = (<<0, 0>>)
        /\
        issued = ({<<1, 0, 0>>, <<1, 0, 1>>})
        /\
        n = (2)
        /\
        ledgerK = (<<0, 1>>)
    )
----

_init ==
    /\ consumed = _TETrace[1].consumed
    /\ used = _TETrace[1].used
    /\ n = _TETrace[1].n
    /\ ledgerD = _TETrace[1].ledgerD
    /\ ledgerK = _TETrace[1].ledgerK
    /\ ledger = _TETrace[1].ledger
    /\ pv = _TETrace[1].pv
    /\ ledgerP = _TETrace[1].ledgerP
    /\ issued = _TETrace[1].issued
----

_next ==
    /\ \E i,j \in DOMAIN _TETrace:
        /\ \/ /\ j = i + 1
              /\ i = TLCGet("level")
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
        /\ ledgerP  = _TETrace[i].ledgerP
        /\ ledgerP' = _TETrace[j].ledgerP
        /\ issued  = _TETrace[i].issued
        /\ issued' = _TETrace[j].issued

\* Uncomment the ASSUME below to write the states of the error trace
\* to the given file in Json format. Note that you can pass any tuple
\* to `JsonSerialize`. For example, a sub-sequence of _TETrace.
    \* ASSUME
    \*     LET J == INSTANCE Json
    \*         IN J!JsonSerialize("AxiomRelease_TTrace_1798566380.json", _TETrace)

=============================================================================

 Note that you can extract this module `AxiomRelease_TEExpression`
  to a dedicated file to reuse `expression` (the module in the 
  dedicated `AxiomRelease_TEExpression.tla` file takes precedence 
  over the module `AxiomRelease_TEExpression` below).

---- MODULE AxiomRelease_TEExpression ----
EXTENDS Sequences, TLCExt, AxiomRelease, Toolbox, Naturals, TLC

expression == 
    [
        \* To hide variables of the `AxiomRelease` spec from the error trace,
        \* remove the variables below.  The trace will be written in the order
        \* of the fields of this record.
        consumed |-> consumed
        ,used |-> used
        ,n |-> n
        ,ledgerD |-> ledgerD
        ,ledgerK |-> ledgerK
        ,ledger |-> ledger
        ,pv |-> pv
        ,ledgerP |-> ledgerP
        ,issued |-> issued
        
        \* Put additional constant-, state-, and action-level expressions here:
        \* ,_stateNumber |-> _TEPosition
        \* ,_consumedUnchanged |-> consumed = consumed'
        
        \* Format the `consumed` variable as Json value.
        \* ,_consumedJson |->
        \*     LET J == INSTANCE Json
        \*     IN J!ToJson(consumed)
        
        \* Lastly, you may build expressions over arbitrary sets of states by
        \* leveraging the _TETrace operator.  For example, this is how to
        \* count the number of times a spec variable changed up to the current
        \* state in the trace.
        \* ,_consumedModCount |->
        \*     LET F[s \in DOMAIN _TETrace] ==
        \*         IF s = 1 THEN 0
        \*         ELSE IF _TETrace[s].consumed # _TETrace[s-1].consumed
        \*             THEN 1 + F[s-1] ELSE F[s-1]
        \*     IN F[_TEPosition - 1]
    ]

=============================================================================



Parsing and semantic processing can take forever if the trace below is long.
 In this case, it is advised to uncomment the module below to deserialize the
 trace from a generated binary file.

\*
\*---- MODULE AxiomRelease_TETrace ----
\*EXTENDS IOUtils, AxiomRelease, TLC
\*
\*trace == IODeserialize("AxiomRelease_TTrace_1798566380.bin", TRUE)
\*
\*=============================================================================
\*

---- MODULE AxiomRelease_TETrace ----
EXTENDS AxiomRelease, TLC

trace == 
    <<
    ([consumed |-> {},ledgerD |-> <<>>,ledger |-> <<>>,pv |-> 0,used |-> {},ledgerP |-> <<>>,issued |-> {},n |-> 0,ledgerK |-> <<>>]),
    ([consumed |-> {},ledgerD |-> <<>>,ledger |-> <<>>,pv |-> 0,used |-> {},ledgerP |-> <<>>,issued |-> {<<1, 0, 0>>},n |-> 1,ledgerK |-> <<>>]),
    ([consumed |-> {},ledgerD |-> <<>>,ledger |-> <<>>,pv |-> 0,used |-> {},ledgerP |-> <<>>,issued |-> {<<1, 0, 0>>, <<1, 0, 1>>},n |-> 2,ledgerK |-> <<>>]),
    ([consumed |-> {1},ledgerD |-> <<0>>,ledger |-> <<1>>,pv |-> 0,used |-> {<<1, 0, 0>>},ledgerP |-> <<0>>,issued |-> {<<1, 0, 0>>, <<1, 0, 1>>},n |-> 2,ledgerK |-> <<0>>]),
    ([consumed |-> {1},ledgerD |-> <<0, 0>>,ledger |-> <<1, 1>>,pv |-> 0,used |-> {<<1, 0, 0>>, <<1, 0, 1>>},ledgerP |-> <<0, 0>>,issued |-> {<<1, 0, 0>>, <<1, 0, 1>>},n |-> 2,ledgerK |-> <<0, 1>>])
    >>
----


=============================================================================

---- CONFIG AxiomRelease_TTrace_1798566380 ----
CONSTANTS
    Requests = { 1 , 2 }
    MaxPV = 2
    MaxDec = 2
    CheckUnused = FALSE
    CheckAtCommit = TRUE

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
\* Generated on Tue Dec 29 17:46:21 UTC 2026