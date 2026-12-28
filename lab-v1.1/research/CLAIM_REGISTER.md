# Claim register v0.2
Status vocabulary: proposed | literature-established-with-assumptions | bounded-model-checked | machine-checked-model | implementation-tested | implementation-refined | independently-reviewed | disproved.
| ID | Claim under study | Assumptions / dependencies | Status | Required evidence |
| --- | --- | --- | --- | --- |
| C01 | OTP perfect secrecy | A12 | literature-established-with-assumptions | Direct Shannon theorem/definition |
| C02 | PQC resistance for specified computational adversary | A01 | proposed | Scheme, parameters, precise reduction/assumptions |
| C03 | P0 complete mediation | A04–A08, deployment A03 | proposed | Effect definition independent of transition, P0 proof, sink coverage/refinement |
| C04 | P1 only permitted release commits | A01,A04–A09; P0,P-SOUND | proposed | Policy semantics soundness and state proof |
| C05 | P2 distinct enrolled principals | A01,A02,A04,A05,A07–A09; P0,P1,P8 | proposed | Canonical subject inequality; enrolment/independence conditional |
| C06 | P3 at most one release | A04,A05,A07; P0 | proposed | Concurrency/recovery trace proof |
| C07 | P4 freshness and revocation | A01,A02,A04,A05,A07,A08; P0,P1 | proposed | Linearization and versions |
| C08 | P5 O1–O8 noninterference | A04–A06,A10,A11; P0,P1 | proposed | Relational proof or scoped bounded check |
| C09 | P6 audit integrity | A01,A04,A05,A07,A08; P0 | proposed | Atomic audit/checkpoint + independent crypto analysis |
| C10 | P7 legitimate success path | A01,A02,A04–A09,A11 | proposed | Positive reachable witness + negative mutations |
| C11 | P8 trusted review-to-sign binding | A01,A04,A05,A08,A09 | proposed | View/confirm/sign/execute correspondence; human comprehension excluded |
| C12 | P-SOUND derivation checker soundness | A04,A06,A11 | proposed | Proof against least fixed point; independent verification |
All modeled properties that affect protected deployment inherit A03; additional assumptions may be identified during formalization, never silently omitted. Detailed per-property assumptions in PROPERTIES.md govern. Add record of exact model version, assumptions, falsification case, command/tool pin, result/hashes, run date and review status per EVIDENCE_PROTOCOL.md.
