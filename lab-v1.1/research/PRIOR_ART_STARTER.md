# Initial comparison to prevent rediscovery (not exhaustive)
| Prior work | Established concept | Research question for AXIOM (not a claim of novelty) |
| --- | --- | --- |
| CaMeL | Separates trusted control from untrusted data; capability-tagged flows and tool-use enforcement | Can effect mediation and transactional authorization be composed with its taint/capability model and explicit approval binding? |
| Proof-carrying authentication / authorization (Appel/Felten; Bauer et al.) | Requester provides proof of authority; trusted proof checker | Can a small bounded derivation and independent deny evaluation be linked to exact state, quorum and effect linearization? |
| seL4 | Machine-checked specified kernel security properties under assumptions | What enforcement/refinement evidence suffices at resource boundaries of our synthetic application? |
| Rushby; Saltzer–Schroeder | Noninterference/channel control; complete mediation | Which observations and resource accesses must be modeled for honest security claims? |
| Abadi et al.; SecPAL | Formal authority, delegation and policy logic | Does a deliberately restricted Datalog fragment cover the use case with smaller proof burden? |
| Cedar; Zelkova | Policy semantics, validation and automated reasoning | What is gained by integrating policy conclusions with protected effect and trusted confirmation proof obligations? |
| OWASP transaction authorization | Review-to-sign binding guidance | What can be formalized about presentation, canonical payload and commitment, separate from human comprehension? |

Potential contribution is a *composition* with explicit assumptions and empirical tradeoffs, not invention of these existing techniques. Phase 1 must identify any directly equivalent systems and articulate a measurable gap or conclude the idea is not novel.
