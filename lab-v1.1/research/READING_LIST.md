# Foundational primary sources, initial search: 2026-12-26
Start here, then expand the bibliography and verify each theorem directly. This is not a systematic review yet.

1. C. E. Shannon (1949), [Communication Theory of Secrecy Systems](https://doi.org/10.1002/j.1538-7305.1949.tb00928.x). Formal meaning of perfect secrecy, limitations.
2. NIST [FIPS 203 ML-KEM](https://csrc.nist.gov/pubs/fips/203/final), [FIPS 204 ML-DSA](https://csrc.nist.gov/pubs/fips/204/final), [FIPS 205 SLH-DSA](https://csrc.nist.gov/pubs/fips/205/final). Separate post-quantum key establishment from authentication and signatures.
3. Appel and Felten (1999), [Proof-Carrying Authentication](https://www.cs.princeton.edu/~appel/papers/says.pdf). Study the idea of providing proof with a request; this is important prior art.
4. [Foundational Proof-Carrying Code, Princeton](https://www.cs.princeton.edu/~appel/fpcc.html). Trusted checker and policy proofs.
5. [seL4 verification FAQ](https://sel4.systems/About/FAQ.html). Existing verified kernel and conditional security properties; examine assumptions, architecture coverage, and what a proof does not cover.
6. [Cedar security and verification](https://docs.cedarpolicy.com/other/security.html). Formal model and testing; authentication is separate.
7. [Lean theorem proving](https://lean-lang.org/theorem_proving_in_lean4/Introduction/) and [Lean FAQ](https://lean-lang.org/faq/). Machine checking and trusted kernel.
8. Leslie Lamport, [TLA+ tools](https://lamport.azurewebsites.net/tla/tools.html) and [Specifying Systems](https://lamport.azurewebsites.net/tla/book-02-02-27.pdf). Modeling concurrency, bounded checks and proof.
9. [Codex prompting guide](https://developers.openai.com/cookbook/examples/codex/codex_prompting_guide). Repository-local instructions and reproducible workflows.

## Essential prior art added in v0.2
10. Debenedetti et al., [Defeating Prompt Injections by Design (CaMeL)](https://arxiv.org/abs/2503.18813). Trusted control/data-flow separation and capability-tagged values; compare its threat model, interpreter and enforcement limits with AXIOM, not a novelty claim.
11. Bauer, Schneider and Felten, [A Proof-Carrying Authorization System](https://www.cs.princeton.edu/techreports/2001/638.pdf). Requester-side proof construction and higher-order logic; distinct from Appel/Felten's earlier paper already listed at #3.
12. Saltzer and Schroeder, [The Protection of Information in Computer Systems](https://www.mit.edu/~Saltzer/publications/protection/). Complete mediation, least privilege, fail-safe defaults and other design principles.
13. Rushby (1992), [Noninterference, Transitivity, and Channel-Control Security Policies](https://www.csl.sri.com/papers/csl-92-2/). Formal noninterference and reference-monitor assumptions; intransitive information flow, unwinding conditions.
14. Abadi, Burrows, Lampson and Plotkin, [A Calculus for Access Control in Distributed Systems](https://research.google/pubs/a-calculus-for-access-control-in-distributed-systems/). Principal and authority logic; compare with initial restricted Datalog fragment.
15. Backes et al., [Semantic-based Automated Reasoning for AWS Access Policies Using SMT (Zelkova)](https://www.amazon.science/publications/semantic-based-automated-reasoning-for-aws-access-policies-using-smt). Policy analysis via formal semantics and SMT; distinguish policy theorem from runtime mediation.
16. Becker, Fournet and Gordon, [SecPAL: Design and Semantics](https://www.microsoft.com/en-us/research/wp-content/uploads/2010/01/jcs-final.pdf). Datalog with constraints and authorization; compare language expressiveness and proofs.
17. OWASP [Transaction Authorization](https://cheatsheetseries.owasp.org/cheatsheets/Transaction_Authorization_Cheat_Sheet.html). Trusted transaction presentation and exact authorization binding, practical security guidance.
18. [OWASP trusted confirmation path for critical actions](https://mas.owasp.org/MASWE/MASVS-AUTH/MASWE-0025/). Deployment constraints for trustworthy review surfaces.
19. [Cedar authorization semantics](https://docs.cedarpolicy.com/auth/authorization.html). Compare forbid/default-deny and error semantics; AXIOM denies on any relevant evaluation uncertainty rather than inheriting another engine's behavior unexamined.
20. Gordon, Abadi and Maffeis, [A Type Discipline for Authorization Policies](https://www.microsoft.com/en-us/research/publication/a-type-discipline-for-authorization-policies/). Logical policy compliance with an arbitrary opponent; prior-art comparison for typed rules and implementation.
