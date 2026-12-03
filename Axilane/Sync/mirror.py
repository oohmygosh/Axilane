#!/usr/bin/env python3
"""Copy only upstream blobs into the read-only mirror; never merge product files."""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "Integration"))
from overlay import tree, make_tree, put, git, commit, rev, require

PREFIX = "Upstream/CarWithin/"
REVISION = "Upstream/revision.json"

def snapshot(base, upstream):
    base, upstream = rev(base), rev(upstream)
    before = tree(base)
    product = {p: e for p, e in before.items() if not p.startswith(PREFIX) and p != REVISION}
    result = dict(product)
    result.update({PREFIX + p: e for p, e in tree(upstream).items()})
    expected = git("rev-parse", upstream + "^{tree}").decode().strip()
    put(result, REVISION, (json.dumps({"commit": upstream, "tree": expected}, indent=2, sort_keys=True) + "\n").encode())
    require({p:e for p,e in result.items() if not p.startswith(PREFIX) and p != REVISION} == product, "Product tree mutated")
    target = make_tree(result)
    require(git("rev-parse", target + ":Upstream/CarWithin").decode().strip() == expected, "Mirror differs from upstream")
    if target == git("rev-parse", base + "^{tree}").decode().strip():
        return base
    candidate = commit(target, [base], "Mirror CarWithin " + upstream[:12] + " (product isolated)")
    require({p:e for p,e in tree(candidate).items() if not p.startswith(PREFIX) and p != REVISION} == product, "Product tree mutated")
    return candidate

if __name__ == "__main__":
    print(snapshot(*sys.argv[1:]))
