"""AXIOM policy fragment (D01): finite, function-free, nonrecursive positive Datalog.

Mirrors proofs/lean/Axiom/Policy.lean in the lab workspace:
  * a snapshot is a finite list of ground facts plus a list of rules;
  * the least fixed point is the closure of the facts under the rules;
  * a certificate is a list of (atom, justification) steps in topological order;
  * check_cert accepts a certificate only if every step follows from the
    snapshot and from atoms already accepted.

This module is a research prototype.  It is tested, not proved.
"""

from __future__ import annotations

from typing import Dict, Iterable, List, Optional, Sequence, Set, Tuple

Atom = Tuple[str, Tuple[int, ...]]                     # ("maker", (1, 101))
Rule = Tuple[str, Tuple[int, ...], List[Tuple[str, Tuple[int, ...]]]]
# Rule = (head predicate, head variables, body atoms as (predicate, variables))
Cert = Sequence[Tuple[Atom, Tuple]]


def _match(body, atoms):
    """Yield every variable assignment that satisfies all body atoms."""
    def rec(i, env):
        if i == len(body):
            yield dict(env)
            return
        pred, vars_ = body[i]
        for p, args in atoms:
            if p != pred or len(args) != len(vars_):
                continue
            new = dict(env)
            ok = True
            for v, val in zip(vars_, args):
                if v in new and new[v] != val:
                    ok = False
                    break
                new[v] = val
            if ok:
                yield from rec(i + 1, new)
    yield from rec(0, {})


def derive(facts: Iterable[Atom], rules: Sequence[Rule]) -> Set[Atom]:
    """Least fixed point of the snapshot (the oracle, not the checker)."""
    out: Set[Atom] = set(facts)
    changed = True
    while changed:
        changed = False
        snapshot = list(out)
        for head_pred, head_vars, body in rules:
            for env in _match(body, snapshot):
                atom = (head_pred, tuple(env[v] for v in head_vars))
                if atom not in out:
                    out.add(atom)
                    changed = True
    return out


def check_cert(facts: Sequence[Atom], rules: Sequence[Rule], cert: Cert) -> Optional[Set[Atom]]:
    """The certificate checker.  Returns the accepted atom set, or None.

    Justification forms: ("fact",) or ("rule", rule_index, substitution dict).
    """
    acc: Set[Atom] = set(facts)
    for atom, just in cert:
        if just[0] == "fact":
            if atom not in facts:
                return None
        elif just[0] == "rule":
            _, idx, sub = just
            if not isinstance(idx, int) or idx < 0 or idx >= len(rules):
                return None
            head_pred, head_vars, body = rules[idx]
            try:
                if atom != (head_pred, tuple(sub[v] for v in head_vars)):
                    return None
                for pred, vars_ in body:
                    if (pred, tuple(sub[v] for v in vars_)) not in acc:
                        return None
            except KeyError:
                return None
        else:
            return None
        acc.add(atom)
    return acc
