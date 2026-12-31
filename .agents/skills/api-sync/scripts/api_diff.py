#!/usr/bin/env python3
"""api_diff.py <spec.json> <flutter-project> [--base api/v1] [--endpoints lib/x.dart] [--all]

Compares a Postman collection (v2) or an OpenAPI / Swagger JSON file with the Dart code.
Reads only. Prints paths, methods and field NAMES: never values, headers or tokens.
Exit 1 when the code calls something that the spec does not have.
YAML spec: convert it to JSON first (the message says how).
"""
import argparse, json, re, sys
from collections import defaultdict
from pathlib import Path

a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
a.add_argument("spec"); a.add_argument("project")
a.add_argument("--base", default="", help="path prefix that the app keeps in its base URL")
a.add_argument("--endpoints", action="append", default=[], help="file that declares the endpoints (default: found by name)")
a.add_argument("--all", action="store_true", help="print full lists")
a = a.parse_args()
ROOT = Path(a.project).resolve()
if not (ROOT / "lib").is_dir():
    sys.exit("no lib/ in the project")
try:
    spec = json.loads(Path(a.spec).read_text(encoding="utf-8-sig"))
except ValueError:
    sys.exit("the spec is not JSON. For YAML: ruby -EUTF-8 -ryaml -rjson -e 'puts JSON.pretty_generate(YAML.load_file(ARGV[0]))' spec.yaml > spec.json")

VAR = re.compile(r"^(:.*|.*\{.*\}.*|<.*>|\d+|[0-9a-f]{24}|[0-9a-f]{8}-[0-9a-f-]{27})$", re.I)
BASE = [s for s in a.base.split("/") if s]


def norm(path):
    path = re.split(r"[?#]", path)[0]
    path = re.sub(r"^(https?://[^/]+|\{\{[^}]+\}\})", "", path)
    segs = [s for s in path.split("/") if s]
    if BASE and segs[:len(BASE)] == BASE:
        segs = segs[len(BASE):]
    elif not BASE:
        while segs and re.fullmatch(r"api|v\d+", segs[0]):
            segs = segs[1:]
    return tuple("{}" if VAR.match(s) else s for s in segs)


# ---- spec ----------------------------------------------------------------
class Ep:
    def __init__(self):
        self.methods, self.names, self.sends, self.gets = set(), set(), set(), defaultdict(set)


eps = defaultdict(Ep)


def kinds(x, out, depth=0):
    """field name -> kinds of value seen: tells which fields may be null."""
    if isinstance(x, dict) and depth < 12:
        for k, v in x.items():
            if not VAR.match(k):
                out[k].add({type(None): "null", bool: "bool", int: "number", float: "number", str: "text"}.get(
                    type(v), "list" if isinstance(v, list) else "object"))
            kinds(v, out, depth + 1)
    elif isinstance(x, list):
        for v in x[:30]:
            kinds(v, out, depth + 1)


def keys(x, out):
    if isinstance(x, dict):
        for k, v in x.items():
            out.add(k)
            keys(v, out)
    elif isinstance(x, list):
        for v in x[:5]:
            keys(v, out)


def postman(items, folder=""):
    for it in items:
        if "item" in it:
            postman(it["item"], it.get("name", ""))
            continue
        r = it.get("request")
        if not isinstance(r, dict):
            continue
        u = r.get("url") or ""
        raw = u if isinstance(u, str) else u.get("raw") or "/".join(map(str, u.get("path") or []))
        e = eps[norm(raw)]
        e.methods.add(r.get("method", "GET").upper()); e.names.add(it.get("name", ""))
        b = r.get("body") or {}
        for f in (b.get("formdata") or []) + (b.get("urlencoded") or []):
            if not f.get("disabled") and f.get("key"):
                e.sends.add(re.split(r"\[", f["key"])[0])
                if str(f.get("value", "")).upper() in ("PUT", "PATCH", "DELETE") and f["key"] == "_method":
                    e.methods.add(f["value"].upper())
        if b.get("mode") == "raw":
            try:
                keys(json.loads(b.get("raw") or "{}"), e.sends)
            except ValueError:
                pass
        for q in (u.get("query") or []) if isinstance(u, dict) else []:
            if q.get("key") and not q.get("disabled"):
                e.sends.add(re.split(r"\[", q["key"])[0])
        for res in it.get("response") or []:
            if (res.get("code") or 200) < 300:
                try:
                    kinds(json.loads(res.get("body") or "{}"), e.gets)
                except ValueError:
                    pass


def schema(s, out, seen=()):
    if not isinstance(s, dict):
        return
    ref = s.get("$ref")
    if ref:
        if ref in seen or not ref.startswith("#/"):
            return
        t = spec
        for part in ref[2:].split("/"):
            t = t.get(part.replace("~1", "/").replace("~0", "~"), {})
        return schema(t, out, seen + (ref,))
    for k in ("allOf", "oneOf", "anyOf"):
        for x in s.get(k) or []:
            schema(x, out, seen)
    for k, v in (s.get("properties") or {}).items():
        t = v.get("type") if isinstance(v, dict) else None
        ts = t if isinstance(t, list) else [t or "object"]
        out[k].update({"string": "text", "integer": "number", "array": "list", "boolean": "bool"}.get(x, x) for x in ts)
        if isinstance(v, dict) and (v.get("nullable") or v.get("x-nullable")):
            out[k].add("null")
        schema(v, out, seen)
    schema(s.get("items"), out, seen)


def openapi():
    base = spec.get("basePath", "") or ""
    if not base and spec.get("servers"):
        base = re.sub(r"^https?://[^/]+", "", spec["servers"][0].get("url", ""))
    for path, ops in (spec.get("paths") or {}).items():
        for m, op in ops.items():
            if m not in ("get", "post", "put", "patch", "delete"):
                continue
            e = eps[norm(base.rstrip("/") + path)]
            e.methods.add(m.upper()); e.names.add(op.get("summary") or op.get("operationId") or "")
            sent = defaultdict(set)
            for p in (ops.get("parameters") or []) + (op.get("parameters") or []):
                if p.get("in") in ("query", "formData"):
                    e.sends.add(p["name"])
                elif p.get("in") == "body":
                    schema(p.get("schema"), sent)
            for c in ((op.get("requestBody") or {}).get("content") or {}).values():
                schema(c.get("schema"), sent)
            e.sends |= set(sent)
            for code, r in (op.get("responses") or {}).items():
                if str(code).startswith("2"):
                    schema(r.get("schema"), e.gets)
                    for c in (r.get("content") or {}).values():
                        schema(c.get("schema"), e.gets)
                        if c.get("example"):
                            kinds(c["example"], e.gets)


if spec.get("paths"):
    openapi()
elif isinstance(spec.get("item"), list):
    postman(spec["item"])
else:
    sys.exit("not a Postman v2 collection and not an OpenAPI / Swagger file")
eps.pop((), None)

for e in eps.values():
    e.sends = {re.split(r"\[", k)[0] for k in e.sends} - {""}  # pledges[] and time[unit] are written without brackets in Dart

# ---- code ----------------------------------------------------------------
STR = re.compile(r"'((?:[^'\\\n]|\\.)*)'|\"((?:[^\"\\\n]|\\.)*)\"")
blank = lambda m: re.sub(r"[^\n]", " ", m.group())
code, words, camel = {}, set(), set()
for p in sorted((ROOT / "lib").rglob("*.dart")):
    s = p.read_text(encoding="utf-8", errors="ignore")
    s = re.sub(r"/\*.*?\*/", blank, s, flags=re.S)
    s = re.sub(r"(?<![:\w])//[^\n]*", blank, s)
    code[p] = s
    for m in STR.finditer(s):
        words.add(m.group(1) if m.group(1) is not None else m.group(2))
    if re.search(r"JsonSerializable|@freezed|@Freezed", s):
        camel |= set(re.findall(r"\b([a-z]\w*)\s*[;,]", s))
words |= {m.group(1) for w in words for m in [re.match(r"(\w+)\[", w)] if m}
snake = {re.sub(r"(?<!^)([A-Z])", r"_\1", c).lower() for c in camel}
known = words | camel | snake

if a.endpoints:
    decl = [ROOT / e for e in a.endpoints]
    for d in decl:
        if d not in code:
            sys.exit(f"no such Dart file: {d}")
else:
    decl = [p for p in code if re.search(r"end_?points?|api_?(constants?|urls?|paths?|routes?|names?)|(^|_)urls?\.", p.name)]
found = {}
for p in decl:
    s = code[p]
    for m in STR.finditer(s):
        raw = m.group(1) if m.group(1) is not None else m.group(2)
        if re.match(r"\s*(import|export|part)\b", s[s.rfind("\n", 0, m.start()) + 1:m.start()]) or re.match(r"https?://", raw):
            continue
        if not re.fullmatch(r"[\w$\{\}./:?=&\-\[\]()!]+", raw) or not re.search(r"[a-z]", raw):
            continue
        t = norm(re.sub(r"\$\{[^}]*\}|\$\w+", "{}", raw))
        if t:
            found.setdefault(t, f"{p.relative_to(ROOT)}:{s.count(chr(10), 0, m.start()) + 1}")


def same(x, y):
    return len(x) == len(y) and all(i == j or "{}" in (i, j) for i, j in zip(x, y))


def best(x, pool):
    """The match with the most fixed words in common, so that user/{} does not hide user/home."""
    hits = [y for y in pool if same(x, y)]
    return max(hits, key=lambda y: sum(i == j != "{}" for i, j in zip(x, y)), default=None)


used = {}
for t in found:
    m = best(t, eps)
    if m and any(i == j != "{}" for i, j in zip(t, m)):
        used[t] = m
        # A role prefix (user/x, provider/x) written once in the code covers both.
        for e in eps:
            if "{}" in t and same(t, e) and any(i == j != "{}" for i, j in zip(t, e)) and all(
                    i == "{}" or i == j for i, j in zip(t, e)):
                used[t, e] = e
covered = set(used.values())


def show(title, items):
    n = len(items) if a.all else 25
    print(f"\n## {title}: {len(items)}")
    for i in items[:n]:
        print("  ", i)
    if len(items) > n:
        print(f"   ... and {len(items) - n} more (--all)")


path = "/".join
print(f"spec: {len(eps)} paths. code: {len(found)} paths in {', '.join(str(p.relative_to(ROOT)) for p in decl) or 'NO FILE: pass --endpoints'}")
gone = [f"{path(t)}   {w}" for t, w in sorted(found.items()) if t not in used]
show("In the code, not in the spec (renamed, removed, or the spec is old)", gone)
show("In the spec, not in the code", [f"{'/'.join(sorted(eps[t].methods))} {path(t)}" for t in sorted(eps) if t not in covered])

late, by = [], defaultdict(set)
for t in sorted(covered):
    e = eps[t]
    m = sorted(k for k in e.sends if k not in known and k != "_method")
    if m:
        late.append(f"{path(t)}: {', '.join(m)}")
    for k, v in e.gets.items():
        by[k] |= v
show("Request fields that the app never names", late)
new = sorted({k for t in covered for k in eps[t].gets if k not in known and not re.fullmatch(r"\d+", k)})
show("Response fields that the app never reads", new)
show("Response fields that can be null or change type (the model must accept it)",
     [f"{k}: {' or '.join(sorted(v - {'null'}) + sorted(v & {'null'}))}" for k, v in sorted(by.items())
      if k in known and ("null" in v or len(v) > 1)])
have = {k for e in eps.values() for k in e.gets}
if have:
    reads = {}
    for p, s in code.items():
        for m in re.finditer(r"\b(?:json|map|data)\??\[\s*['\"](\w+)['\"]\s*\]|JsonKey\([^)]*?name:\s*['\"](\w+)['\"]", s):
            reads.setdefault(m.group(1) or m.group(2), f"{p.relative_to(ROOT)}:{s.count(chr(10), 0, m.start()) + 1}")
    show("Fields the app reads that no example response has", [f"{k}   {w}" for k, w in sorted(reads.items()) if k not in have])
else:
    print("\nThe spec has no example responses, so response fields were not compared.")
print(f"\nRESULT: {len(gone)} paths in the code are not in the spec")
sys.exit(1 if gone or not decl else 0)
