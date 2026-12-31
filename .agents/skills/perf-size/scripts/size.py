#!/usr/bin/env python3
"""size.py <flutter-project>             what makes the app big: assets, fonts, packages
   size.py <file.apk|.aab|.ipa>          what is inside a build
   size.py <before> <after>              two builds of the same kind compared

Reads only. Sizes in a build are the compressed ones. A store download is smaller than the
file: Google Play sends one ABI and one screen density, the App Store thins the app.
"""
import hashlib, re, sys, zipfile
from collections import defaultdict
from pathlib import Path

MB = 1024 * 1024
fmt = lambda n: f"{n / MB:8.2f} MB" if abs(n) >= MB / 100 else f"{n / 1024:8.1f} KB"


def group(n):
    abi = re.search(r"(?:^|/)lib/([\w-]+)/", n)
    if abi:
        f = n.rsplit("/", 1)[-1]
        return f"native {abi.group(1)}: " + {"libapp.so": "Dart code", "libflutter.so": "Flutter engine"}.get(f, "plugins")
    if "App.framework/App" in n and "flutter_assets" not in n:
        return "native: Dart code"
    if "Flutter.framework/" in n:
        return "native: Flutter engine"
    if "flutter_assets/" in n:
        p = n.split("flutter_assets/", 1)[1]
        return "assets: fonts" if re.search(r"\.(ttf|otf|woff2?)$", p) else "assets: packages" if p.startswith("packages/") else "assets: app"
    if n.endswith(".dex"):
        return "Java/Kotlin code"
    if re.search(r"(^|/)Frameworks/", n):
        return "native: plugins"
    if re.search(r"(^|/)res/|resources\.(arsc|pb)$|Assets\.car$", n):
        return "native resources"
    if n.startswith("BUNDLE-METADATA/"):
        return "metadata (not downloaded)"
    return "other"


def build(p):
    if not zipfile.is_zipfile(p):
        sys.exit(f"{p}: not an .apk, .aab or .ipa")
    g, f = defaultdict(int), {}
    with zipfile.ZipFile(p) as z:
        for i in z.infolist():
            g[group(i.filename)] += i.compress_size
            f[i.filename] = i.compress_size
    return p.stat().st_size, g, f


def show_build(p):
    total, g, f = build(p)
    print(f"{p.name}: {fmt(total).strip()} on disk\n")
    for k, v in sorted(g.items(), key=lambda x: -x[1]):
        print(f"{fmt(v)}  {k}")
    abis = {re.search(r"lib/([\w-]+)/", n).group(1) for n in f if re.search(r"(^|/)lib/[\w-]+/", n)}
    if p.suffix == ".apk" and len(abis) > 1:
        print(f"\nThis APK holds {len(abis)} ABIs ({', '.join(sorted(abis))}): use --split-per-abi or an app bundle to compare fairly")
    print("\nLargest files")
    for n, v in sorted(f.items(), key=lambda x: -x[1])[:15]:
        print(f"{fmt(v)}  {n}")


def compare(a, b):
    (ta, ga, fa), (tb, gb, fb) = build(a), build(b)
    if a.suffix != b.suffix:
        sys.exit("compare two files of the same kind")
    print(f"before {fmt(ta).strip()}   after {fmt(tb).strip()}   change {fmt(tb - ta).strip()} ({(tb - ta) / ta * 100:+.1f}%)\n")
    for k in sorted(set(ga) | set(gb), key=lambda k: -abs(gb[k] - ga[k])):
        if gb[k] != ga[k]:
            print(f"{fmt(gb[k] - ga[k])}  {k}")
    print("\nLargest changes by file")
    for n in sorted(set(fa) | set(fb), key=lambda n: -abs(fb.get(n, 0) - fa.get(n, 0)))[:12]:
        d = fb.get(n, 0) - fa.get(n, 0)
        if d:
            print(f"{fmt(d)}  {n}{' (new)' if n not in fa else ' (removed)' if n not in fb else ''}")


def dims(p):
    b = p.open("rb").read(40)
    if b[:8] == b"\x89PNG\r\n\x1a\n":
        return int.from_bytes(b[16:20], "big"), int.from_bytes(b[20:24], "big")
    if b[:4] == b"RIFF" and b[8:16] == b"WEBPVP8X":
        return int.from_bytes(b[24:27], "little") + 1, int.from_bytes(b[27:30], "little") + 1
    if b[:2] == b"\xff\xd8":
        d, i = p.read_bytes(), 2
        while i + 9 < len(d) and d[i] == 0xFF:
            if 0xC0 <= d[i + 1] <= 0xCF and d[i + 1] not in (0xC4, 0xC8, 0xCC):
                return int.from_bytes(d[i + 7:i + 9], "big"), int.from_bytes(d[i + 5:i + 7], "big")
            i += 2 + int.from_bytes(d[i + 2:i + 4], "big")
    return None


def project(root):
    spec = (root / "pubspec.yaml").read_text(encoding="utf-8")
    m = re.search(r"^flutter:[^\n]*\n((?:[ \t#][^\n]*\n|\n)*)", spec + "\n", re.M)
    body = re.sub(r"^\s*#.*$", "", m.group(1), flags=re.M) if m else ""
    listed = [x.strip("'\"") for x in re.findall(r"^\s+-\s+(?:asset:\s*|path:\s*)?(['\"]?[\w./@ -]+['\"]?)\s*$", body, re.M)]
    files = set()
    for e in listed:
        p = root / e
        if p.is_file():
            files.add(p)
        elif p.is_dir():
            # A folder entry takes its own files and the 2.0x style variants, not every subfolder.
            files |= {f for f in p.iterdir() if f.is_file() and f.name != ".DS_Store"}
            files |= {f for d in p.iterdir() if d.is_dir() and re.fullmatch(r"\d+(\.\d+)?x", d.name) for f in d.iterdir() if f.is_file()}
    print(f"{len(files)} bundled files, {fmt(sum(f.stat().st_size for f in files)).strip()}\n")
    kinds = defaultdict(lambda: [0, 0])
    for f in files:
        kinds[f.suffix.lower() or "none"][0] += 1
        kinds[f.suffix.lower() or "none"][1] += f.stat().st_size
    for k, (n, v) in sorted(kinds.items(), key=lambda x: -x[1][1])[:10]:
        print(f"{fmt(v)}  {k} x{n}")
    rel = lambda f: str(f.relative_to(root))
    print("\nLargest")
    for f in sorted(files, key=lambda f: -f.stat().st_size)[:15]:
        d = dims(f)
        print(f"{fmt(f.stat().st_size)}  {rel(f)}{f'  {d[0]}x{d[1]}' if d else ''}")

    big = [(f, dims(f)) for f in files if f.suffix.lower() in (".png", ".jpg", ".jpeg", ".webp")]
    big = [(f, d) for f, d in big if d and max(d) > 1600]
    if big:
        print(f"\nWider or taller than 1600 px: {len(big)} (each uses width x height x 4 bytes of memory when drawn without cacheWidth)")
        for f, d in sorted(big, key=lambda x: -x[1][0] * x[1][1])[:10]:
            print(f"{fmt(d[0] * d[1] * 4)} in memory  {rel(f)}")

    by = defaultdict(list)
    for f in files:
        by[hashlib.sha1(f.read_bytes()).hexdigest()].append(f)
    dup = [v for v in by.values() if len(v) > 1 and v[0].stat().st_size > 0]
    if dup:
        print(f"\nSame file more than once: {len(dup)}")
        for v in sorted(dup, key=lambda v: -v[0].stat().st_size * (len(v) - 1))[:10]:
            n = sorted(rel(f) for f in v)
            print(f"{fmt(v[0].stat().st_size * (len(v) - 1))} wasted  {len(v)} copies: " + ", ".join(n[:3]) + (" ..." if len(n) > 3 else ""))

    # flutter_gen puts every path in one generated file: a use is the accessor, not the path.
    text, gen = "", ""
    for p in (root / "lib").rglob("*.dart"):
        s = p.read_text(encoding="utf-8", errors="ignore")
        if re.search(r"GENERATED CODE|FlutterGen", s[:400]):
            gen += s
        else:
            text += s
    for p in [root / "pubspec.yaml", *root.glob("*.yaml")]:
        text += "" if p.name == "pubspec.lock" else re.sub(r"^\s+-\s+[\w./]+/\s*$", "", p.read_text(encoding="utf-8", errors="ignore"), flags=re.M)
    names = defaultdict(set)
    for g in re.finditer(r"\b(?:get|const \w+|const) (\w+)\s*=>?\s*(?:const\s+)?(?:\w+\(\s*)?['\"]([^'\"]+)", gen):
        names[g.group(2)].add(g.group(1))
    words, dead = set(re.findall(r"\w+", text)), []
    # 'assets/x/${name}.png': anything that starts like that may be used.
    built = {x for x in re.findall(r"['\"]((?:assets|asset|lib|packages)/[^'\"$]*)\$", text)}
    for f in files:
        r = re.sub(r"/\d+(\.\d+)?x/", "/", rel(f))
        if f.suffix.lower() in (".ttf", ".otf", ".json", ".arb", ".env", ".frag") or r.startswith(tuple(built)):
            continue
        if r not in text and f.name not in text and not names[r] & words:
            dead.append(f)
    if dead:
        print(f"\nNo use found: {len(dead)}, {fmt(sum(f.stat().st_size for f in dead)).strip()} (search for the name again before deleting: it may come from the server or from native code)")
        for f in sorted(dead, key=lambda f: -f.stat().st_size)[:20]:
            print(f"{fmt(f.stat().st_size)}  {rel(f)}")

    fonts = [f for f in files if f.suffix.lower() in (".ttf", ".otf")]
    if len(fonts) > 6:
        print(f"\n{len(fonts)} font files, {fmt(sum(f.stat().st_size for f in fonts)).strip()}: check that every weight is used")


args = [Path(x) for x in sys.argv[1:]]
if not 1 <= len(args) <= 2 or not all(x.exists() for x in args):
    sys.exit(__doc__)
if len(args) == 2:
    compare(*args)
elif args[0].is_dir():
    if not (args[0] / "pubspec.yaml").is_file():
        sys.exit("no pubspec.yaml: pass the app's own folder")
    project(args[0].resolve())
else:
    show_build(args[0])
