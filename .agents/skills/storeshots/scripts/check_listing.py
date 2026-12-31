#!/usr/bin/env python3
"""check_listing.py <listing.txt>: field lengths of a store listing (template in reference.md).

Exit 1 when a field is over its store limit. Empty fields and risks are WARN.
"""
import re
import sys

LIMITS = {
    "Name": 30, "Subtitle": 30, "Keywords": 100, "Promotional text": 170,
    "Description": 4000, "What's New": 4000,
    "Title": 30, "Short description": 80, "Full description": 4000,
}
FIELD = re.compile(r"^(%s) (AR|EN):[ \t]*(.*)$" % "|".join(map(re.escape, LIMITS)))
HEADING = re.compile(r"^(App Store Connect|Google Play Console|Graphic assets)\b")


def read(path):
    fields, key = {}, None
    for line in open(path, encoding="utf-8-sig").read().splitlines():
        if m := FIELD.match(line):
            key = (m[1], m[2])
            if key in fields:
                sys.exit(f"{m[1]} {m[2]} appears twice")
            fields[key] = [re.sub(r"^\(≤[^)]*\)\s*", "", m[3])]
        elif HEADING.match(line):
            key = None
        elif key:
            fields[key].append(line)
    return {k: "\n".join(v).strip() for k, v in fields.items()}


fields = read(sys.argv[1])
if not fields:
    sys.exit("no fields found: use the template in reference.md")
failed = False
for (name, lang), text in fields.items():
    size, notes = len(text), []
    bad = size > LIMITS[name] or (name == "Name" and size == 1)
    if not text:
        notes.append("WARN empty")
    if name == "Keywords" and text:
        size_b = len(text.encode())
        notes.append(f"{size_b} bytes")
        if size_b > 100 and not bad:
            notes.append("WARN Apple documents a limit of 100 BYTES; within it: "
                         + text.encode()[:101].decode(errors="ignore").rpartition(",")[0])
        words = text.split(",")
        if any(w != w.strip() for w in words):
            notes.append("WARN spaces around commas are wasted")
        if short := [w for w in words if len(w.strip()) < 3]:
            notes.append(f"WARN Apple wants more than two characters: {short}")
        if len({w.strip().lower() for w in words}) < len(words):
            notes.append("WARN repeated keyword")
    failed |= bad
    print(f"{'FAIL' if bad else 'ok  '} {name} {lang}: {size}/{LIMITS[name]}", *notes, sep=" | ")
sys.exit(int(failed))
