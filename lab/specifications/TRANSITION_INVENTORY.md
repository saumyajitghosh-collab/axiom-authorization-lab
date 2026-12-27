# Transition inventory and P0 falsification plan (v0.3)
Status: design scaffold; not an executable model, not a proof. Preserve P0 statement in PROPERTIES.md. Formal model must independently enumerate effects E(S,S',event) from resource-access events, emissions and state deltas, not labels or success flags written by authorization code. Enumerate every transition, including ordinary, malicious, administrative and failure paths.

## Named candidate transitions
| ID | Transition | Expected effect and authority |
|---|---|---|
| T01 | Init | Initial trusted configuration; state construction only, no runtime release |
| T02 | Propose | Store untrusted proposal; no protected release or untrusted fact promotion |
| T03 | ReviewConfirm | Read authorized review data, bind view/confirm/sign envelope P8 |
| T04 | Validate | Pure proof/guard computation or authorized fact read; no release |
| T05 | CommitRelease | Atomically consume verified decision and unique ID, mutate synthetic ledger, append audit |
| T06 | ReadData | Scoped protected read and controlled response |
| T07 | Emit | Scoped transfer to typed sink incl. export/tool/agent context |
| T08 | UpdatePolicy | Dedicated administrative authorization, immutable version increment |
| T09 | EnrolRotateRevoke | Dedicated identity administration, canonical subject mapping and version change |
| T10 | ReadAudit | Scoped audit access, low-observer projection |
| T11 | Checkpoint | Dedicated checkpoint authority; retain durable consumed-ID and audit evidence |
| T12 | CrashRecover | Authorized recovery; no duplicate effect or stale checkpoint restoration |
| T13 | Reject | Invalid/expired/oversize/unknown request; no protected mutation or unauthorized disclosure |
| T14 | Declassify | Separately authorized explicit information transfer; D empty across tenants initially |
| T15 | BypassAttempt | Adversarial direct synthetic resource-adapter invocation; must not produce a protected effect without monitor authority |
| T16 | UpdateProtectedData | Authorized scoped protected record write; schema and version controls |
| T17 | Tick | Logical clock progression under defined public scheduling semantics |
| T18 | EmitTelemetry | Explicitly scoped low-visible logs/metrics/events; no implicit high data |
| T19 | AuditAppend | Only authorized monitor-derived audit append or separately scoped audit operation |
| T20 | StoreApproval | Validated, bound approval record creation; no release |

## Bypass is testable, not assumed away
T15 is enabled for any untrusted principal requesting a direct synthetic ledger adapter action. Define the candidate effect independently: changing the ledger's release record for a request (and any observable ledger emission) is in E, no matter which transition performs it.

Baseline outer action accepts all typed attempted calls, but protected adapter guard checks an actual monitor-owned, effect-bound, freshly validated and consumable decision at linearization. For an ordinary direct invocation without this decision, choose denial/no protected effect. Invalid and malformed calls are not removed from the action space. Legitimate T05 must reach a release with a consumed witness (P7). The raw path cannot mint decision evidence.

### Required negative control M-P0-01 (local synthetic model only)
Take a model revision copy and remove only T15's monitor-authorization guard in the synthetic adapter, allowing the candidate ledger effect even when no monitor decision exists. Keep E, the invariant P0, input generation, reachable initial state, policy and all other transition definitions identical. Expected result:
1. From initialized state, submit a well-typed synthetic release as an unprivileged agent, without an actual decision.
2. T15 produces the independently enumerated ledger release effect e.
3. P0 requires a matching actual validated decision; none exists.
4. Model checker returns a trace witnessing violation; theorem attempt fails or is refuted by that concrete state.
Baseline expected result: identical attempted request denied, ledger unchanged, P0 preserved for that trace. Positive T05 with valid independent approvals must succeed.
Record exact baseline/mutant model revision IDs, one-guard diff, artifact hashes, bound and counterexample. This is a planned mutation test, NOT an observed run. Never mutate a production or external system. If the mutant still passes, inspect E/coverage or mutation reachability and mark P0 falsification gate failed; don't weaken P0 or silently drop T15.

### Required negative control M-P0-02
Rename the mutation's effect-producing transition (or add an equivalent separate recovery route) without altering the underlying effect. P0 must still report the violating effect. This detects implementations of E that inspect a transition name instead of actual protected effects. No external targets.

In Phase 1 check the sink inventory is adequate for the synthetic model; add unmodeled adapters explicitly. In Phase 2 implement the TLA+/Lean transition relation and these fixtures; do not assert checks passed until reproducible evidence exists.
