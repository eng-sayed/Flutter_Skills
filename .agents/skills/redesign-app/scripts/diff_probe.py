#!/usr/bin/env python3
"""diff_probe.py <base.txt> <redesign.txt>: differences between two probe runs.

Exit 1 when something differs or when nothing was compared.
"""
import sys


def read(path):
    rows = {}
    for line in open(path, encoding="utf-8", errors="replace"):
        parts = line.rstrip("\n").split(" | ")
        rows[tuple(parts[:-1])] = parts[-1]
    return rows


base, new = read(sys.argv[1]), read(sys.argv[2])
both = [k for k in base if k in new]
changed = [k for k in both if base[k] != new[k]]
print(f"compared {len(both)}, different {len(changed)}")
for k in changed:
    print("DIFF", " | ".join(k), "\n   base", base[k][:300], "\n   now ", new[k][:300])
for name, one, other in (("ONLY IN BASE", base, new), ("ONLY IN REDESIGN", new, base)):
    for k in sorted(set(one) - set(other)):
        print(name, " | ".join(k), "|", one[k][:160])
sys.exit(1 if changed or not both or set(base) != set(new) else 0)
