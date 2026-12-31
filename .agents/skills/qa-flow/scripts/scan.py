#!/usr/bin/env python3
"""scan.py <flutter-project> [--log flutter-run.log] : what to test, and what can be seen without running.

Reads only. Lists the screens and sheets, compares the translation files, and finds fixed
left/right, fixed text and lists without an empty state. With --log: groups the errors of a run.
Exit 1 when a translation is missing or the log has errors.
"""
import argparse, json, re, sys
from collections import Counter, defaultdict
from pathlib import Path

a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
a.add_argument("project"); a.add_argument("--log")
a = a.parse_args()
ROOT = Path(a.project).resolve()
if not (ROOT / "pubspec.yaml").is_file():
    sys.exit("no pubspec.yaml: pass the app's own folder")
bad = 0


def show(title, items, n=15):
    print(f"\n## {title}: {len(items)}")
    for i in items[:n]:
        print("  ", i)
    if len(items) > n:
        print(f"   ... and {len(items) - n} more")


def blank(m):
    return re.sub(r"[^\n]", " ", m.group())


code = {}
for p in sorted((ROOT / "lib").rglob("*.dart")):
    s = p.read_text(encoding="utf-8", errors="ignore")
    if re.search(r"\.(g|gen|gr|freezed|config|mocks)\.dart$", p.name) or re.search(r"^// GENERATED CODE", s[:600], re.M | re.I):
        continue
    s = re.sub(r"/\*.*?\*/", blank, s, flags=re.S)
    code[p] = re.sub(r"(?<![:\w])//[^\n]*", blank, s)


def find(rx, f=lambda m: ""):
    out = []
    for p, s in code.items():
        for m in re.finditer(rx, s):
            out.append(f"{p.relative_to(ROOT)}:{s.count(chr(10), 0, m.start()) + 1} {f(m)}".rstrip())
    return out


# ---- what to open --------------------------------------------------------
show("Screens", find(r"class (\w+(?:Screen|Page|View))\s+extends\s+(?:Stateless|Stateful|Hook|Consumer)\w*", lambda m: m.group(1)), 200)
show("Sheets and dialogs", find(r"\b(showModalBottomSheet|showDialog|showCupertinoDialog|showGeneralDialog|showCupertinoModalPopup)\b", lambda m: m.group(1)), 60)

# ---- translations --------------------------------------------------------
LANGS = r"ar|en|fr|ur|tr|es|de|hi|fa|id"
groups = defaultdict(dict)
for d in ("assets", "asset", "lib", "l10n", "translations", "lang"):
    for p in (ROOT / d).rglob("*"):
        m = re.match(rf"(.*?[_-])?({LANGS})([_-][A-Za-z]{{2}})?\.(json|arb)$", p.name)
        if m and p.is_file():
            groups[(p.parent, m.group(1) or "", m.group(4))][m.group(2)] = p


def flat(x, pre=""):
    if isinstance(x, dict):
        for k, v in x.items():
            if not k.startswith("@"):
                yield from flat(v, f"{pre}.{k}" if pre else k)
    else:
        yield pre, x


for (folder, _, _), files in groups.items():
    data = {}
    for l, p in files.items():
        try:
            data[l] = dict(flat(json.loads(p.read_text(encoding="utf-8-sig"))))
        except ValueError as e:
            bad = 1
            print(f"\nFAIL {p.relative_to(ROOT)} is not valid JSON: {e}")
    every = sorted(set().union(*data.values())) if data else []
    print(f"\n## Translations in {folder.relative_to(ROOT)}: {', '.join(f'{l} {len(d)}' for l, d in sorted(data.items()))}")
    if len(data) < 2:
        continue
    for l, d in sorted(data.items()):
        miss = [k for k in every if k not in d]
        empty = [k for k in d if isinstance(d[k], str) and not d[k].strip()]
        if miss:
            bad = 1
            show(f"FAIL missing in {l}", miss)
        if empty:
            show(f"empty in {l}", empty)
    args = lambda v: Counter(re.findall(r"\{\w*\}", v)) if isinstance(v, str) else None
    odd = [k for k in every if len({tuple(sorted(args(d[k]).items())) for d in data.values() if k in d and args(d[k]) is not None}) > 1]
    if odd:
        bad = 1
        show("FAIL different {arguments} between languages", odd)
    if "ar" in data and "en" in data:
        same = [k for k in every if isinstance(data["ar"].get(k), str) and data["ar"][k] == data["en"].get(k)
                and re.search(r"[A-Za-z]{3}", data["ar"][k]) and not re.search(r"https?:|@", data["ar"][k])]
        if same:
            show("English text inside the Arabic file", same)

# ---- code ----------------------------------------------------------------
show("Fixed left/right (wrong in one of the two directions)", find(
    r"EdgeInsets\.only\([^)]*\b(?:left|right):|EdgeInsets\.fromLTRB|Alignment\.(?:center|top|bottom)(?:Left|Right)\b|TextAlign\.(?:left|right)\b"
    r"|\bPositioned\([^;]{0,80}?\b(?:left|right):|BorderRadius\.only\([^)]*(?:Left|Right):"))
show("Arabic text fixed in the code (stays Arabic in English)", find(r"\bText\(\s*(?:const\s+)?['\"][^'\"\n]*[\u0600-\u06FF]"))
dark = find(r"\bdarkTheme\s*:|ThemeMode\.(?:dark|system)")
if dark:
    show("Dark mode is supported, fixed white or black", find(r"\bColors\.(?:white|black)\b(?!\.)"))
lists = [str(p.relative_to(ROOT)) for p, s in code.items() if re.search(r"(ListView|GridView|SliverList|SliverGrid)\.(builder|separated)", s)
         and not re.search(r"isEmpty|isNotEmpty|empty", s, re.I)]
show("Lists with nothing about 'empty' in the same file (check on screen)", lists)

# ---- log -----------------------------------------------------------------
if a.log:
    c = Counter()
    for l in Path(a.log).read_text(errors="ignore").splitlines():
        l = re.sub(r"^(flutter: |\[[^\]]*\] |I/flutter \(\s*\d+\): )+", "", l.strip())
        if re.search(r"overflowed by|EXCEPTION CAUGHT BY|Unhandled Exception|Failed assertion|setState\(\) called after dispose|was used after being disposed|"
                     r"type '.*' is not a subtype|Null check operator|RangeError|No host specified|Localization key .* not found|Unable to load asset", l):
            c[re.sub(r"0x[0-9a-f]+|#[0-9a-f]{5}|https?://\S+", "…", l)[:180]] += 1
    show("Errors in the log", [f"{n}x {t}" for t, n in c.most_common()], 40)
    bad = bad or bool(c)
print("\nRESULT:", "fix or explain the FAIL and log lines" if bad else "nothing blocking from here. Now test on a device")
sys.exit(bool(bad))
