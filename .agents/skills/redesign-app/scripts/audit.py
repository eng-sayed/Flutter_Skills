#!/usr/bin/env python3
"""audit.py <app-dir> [base-ref]: what the redesign dropped or added in lib/.

Compares counts of the things that carry behaviour (callbacks, conditions,
navigation, validators, translation keys, injected cubits, input flags), then
lists lost files, classes and private widgets that nothing uses any more.
A line here is a question to answer in the code, not a bug by itself.
"""
import collections
import io
import re
import subprocess
import sys
import tarfile
from pathlib import Path

app = Path(sys.argv[1]).resolve()
base = sys.argv[2] if len(sys.argv) > 2 else "origin/main"

PATTERNS = {
    "callback": r"\b(?:on[A-Z]\w*|validator|listener|listenWhen|buildWhen)\s*:\s*[^\n,]{1,80}",
    "condition": r"\bif \((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\)",
    "navigation": r"\bGo\.\w+(?:<[^>]*>)?\((?:const )?\w*",
    "validator": r"\bValidators?\.\w+",
    "text": r"\bLocaleKeys\.\w+",
    "cubit": r"\b(?:injector|context\.(?:read|watch|select)|BlocProvider\.of)<[^>]+>",
    "flag": r"\b(?:readOnly|autofocus|canPop|isDismissible|barrierDismissible|enableDrag"
    r"|obscureText|maxLength|enabled|reverse|keyboardType|inputType|inputFormatters"
    r"|textInputAction)\s*:\s*[\w.!]+",
}
GENERATED = re.compile(r"\.g\.dart$|\.gen\.dart$|firebase_options\.dart$")
CLASS = re.compile(r"^(?:abstract |final |sealed |base )*(?:class|enum|mixin) (\w+)", re.M)


def base_files():
    blob = subprocess.run(
        ["git", "-C", str(app), "archive", base, "lib"], capture_output=True, check=True
    ).stdout
    with tarfile.open(fileobj=io.BytesIO(blob)) as tar:
        return {
            m.name: tar.extractfile(m).read().decode()
            for m in tar.getmembers()
            if m.isfile() and m.name.endswith(".dart") and not GENERATED.search(m.name)
        }


def current_files():
    return {
        str(p.relative_to(app)): p.read_text()
        for p in (app / "lib").rglob("*.dart")
        if not GENERATED.search(p.name)
    }


def tidy(text):
    text = re.sub(r"(?<!:)//[^\n]*", "", text)
    return re.sub(r"\s+", " ", text)


def count(files):
    found = {k: collections.Counter() for k in PATTERNS}
    where = collections.defaultdict(set)
    for name, text in files.items():
        text = tidy(text)
        for kind, pattern in PATTERNS.items():
            for m in re.finditer(pattern, text):
                key = re.sub(r"\s+", "", m[0]).rstrip(",)")
                found[kind][key] += 1
                where[key].add(name.rsplit("/", 1)[-1])
    return found, where


old, new = base_files(), current_files()
(a, where_a), (b, where_b) = count(old), count(new)
for kind in PATTERNS:
    for title, diff, where in (
        ("GONE", a[kind] - b[kind], where_a),
        ("NEW", b[kind] - a[kind], where_b),
    ):
        for key, n in sorted(diff.items()):
            print(f"{kind} {title} x{n} {key[:140]}  [{', '.join(sorted(where[key])[:3])}]")

LOGIC = re.compile(
    r"/(data|domain|network|cubits?|bloc|blocs|repositories|models|notifications|socket)/"
)
VIEW = re.compile(r"/presentation/(views?|screens?|widgets|imports)/")
outside = sorted(
    f
    for f in set(old) | set(new)
    if old.get(f) != new.get(f) and LOGIC.search(f) and not VIEW.search(f)
)
print("\nLOGIC FILES CHANGED (formatting included):", *(outside or ["none"]), sep="\n  ")
print("\nFILES LOST:", *(sorted(set(old) - set(new)) or ["none"]), sep="\n  ")
classes = lambda files: {c for t in files.values() for c in CLASS.findall(t)}
print("\nCLASSES LOST:", *(sorted(classes(old) - classes(new)) or ["none"]), sep="\n  ")


def uses(files):
    """How often each name is constructed or read, its declaration aside."""
    found = collections.Counter()
    for text in files.values():
        text = re.sub(r"\b(?:class|enum|mixin) \w+[^\n]*", "", tidy_lines(text))
        text = re.sub(r"\b_?[A-Z]\w*(?:\.\w+)?\(\{", "", text)
        found.update(re.findall(r"\b(\w+)\b(?=[(.<])", text))
    return found


def tidy_lines(text):
    return re.sub(r"(?<!:)//[^\n]*", "", text)


used_old, used_new = uses(old), uses(new)
unused = [
    c
    for c in sorted(classes(old) & classes(new))
    if used_old[c] and not used_new[c]
]
print("\nSTILL DECLARED, NO LONGER USED:", *(unused or ["none"]), sep="\n  ")
