#!/usr/bin/env python3
"""trace.py <trace.txt|-> <flutter-project> [--symbols dir-or-file] : from a stack trace to the code.

Reads only. Understands Dart traces, Crashlytics text and obfuscated traces (needs the symbols
of the SAME build). Prints the error, the app's own frames with a few lines of code, and the
last commits on those lines. The first frame of the app is where to start, not proof of the cause.
"""
import argparse, re, shutil, subprocess, sys, tempfile
from pathlib import Path

a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
a.add_argument("trace"); a.add_argument("project"); a.add_argument("--symbols")
a = a.parse_args()
ROOT = Path(a.project).resolve()
if not (ROOT / "pubspec.yaml").is_file():
    sys.exit("no pubspec.yaml: pass the app's own folder")
pub = (ROOT / "pubspec.yaml").read_text(encoding="utf-8")
name = re.search(r"^name:\s*(\S+)", pub, re.M).group(1)
ver = re.search(r"^version:\s*(\S+)", pub, re.M)
if a.trace != "-" and not Path(a.trace).is_file():
    sys.exit(f"no such file: {a.trace}")
text = sys.stdin.read() if a.trace == "-" else Path(a.trace).read_text(encoding="utf-8", errors="ignore")


def run(*c):
    try:
        r = subprocess.run(c, cwd=ROOT, capture_output=True, text=True)
    except FileNotFoundError:
        return 1, f"{c[0]} not found"
    return r.returncode, r.stdout.strip() or r.stderr.strip()


print(f"project: {name} {ver.group(1) if ver else ''}  commit {(lambda c, o: o if c == 0 else '?')(*run('git', 'log', '-1', '--format=%h %cd', '--date=short'))}")
print("Compare that version with the one in the crash report: line numbers only fit the same code.")

def by_address(s):
    """Flutter 3.50.3's own symbolize stops with 'Cannot locate isolate instructions section'."""
    ndk = Path.home() / "Library/Android/sdk/ndk"
    tools = [shutil.which("llvm-symbolizer")] + sorted(map(str, ndk.glob("*/toolchains/llvm/prebuilt/*/bin/llvm-symbolizer")), reverse=True)
    tool = next((t for t in tools if t), None)
    if not tool and not (shutil.which("atos") and s.read_bytes()[:4] == b"\xcf\xfa\xed\xfe"):
        sys.exit("STOP: flutter symbolize failed and there is no llvm-symbolizer (it comes with the Android NDK)")
    out = []
    for l in text.splitlines():
        m = re.search(r"^\s*#(\d+)\s+abs\s+[0-9a-f]+\s+virt\s+([0-9a-f]+)", l)
        if not m:
            out.append(l)
            continue
        # A trace holds return addresses: one byte back is the call itself.
        addr = hex(max(int(m.group(2), 16) - 1, 0))
        if tool:
            t = run(tool, f"--obj={s.resolve()}", "--output-style=GNU", "--functions", "--inlines", addr)[1].splitlines()
            out += [f"#{m.group(1)} {fn} ({at})" for fn, at in zip(t[::2], t[1::2])]
        else:
            t = run("xcrun", "atos", "-o", str(s.resolve()), "-l", "0x0", "-fullPath", addr)[1]
            out.append(f"#{m.group(1)} {t}")
    return "\n".join(out), Path(tool).name if tool else "atos"


# ---- obfuscated / AOT ----------------------------------------------------
if re.search(r"^\s*#\d+\s+abs\s+[0-9a-f]+|_kDartIsolateSnapshotInstructions", text, re.M):
    arch = re.search(r"arch:\s*(\w+)", text)
    arch = arch.group(1) if arch else ""
    build = re.search(r"build_id:\s*'?([0-9a-f]+)", text)
    if not a.symbols:
        sys.exit(f"\nSTOP: this trace has addresses only ({arch or 'unknown arch'}). It needs the .symbols file of that exact build:\n"
                 "  --symbols <the folder given to --split-debug-info>, or app.android-arm64.symbols / app.ios-arm64.symbols\n"
                 "A file from another build gives wrong lines. No symbols kept = this trace cannot be read.")
    s = Path(a.symbols)
    if s.is_dir():
        osn = "ios" if re.search(r"os:\s*ios", text) else "android"
        want = [p for p in s.rglob("*.symbols") if osn in p.name and p.stem.endswith("-" + (arch or "arm64"))]
        if len(want) != 1:
            sys.exit(f"STOP: expected one {osn} {arch} symbols file in {s}, found {len(want)}. Pass the file itself")
        s = want[0]
    if build and bytes.fromhex(build.group(1)) not in s.read_bytes():
        sys.exit(f"STOP: {s.name} is from another build (build_id {build.group(1)[:12]}… is not in it)")
    with tempfile.NamedTemporaryFile("w", suffix=".txt", delete=False) as f:
        f.write(text)
    code, out = run("flutter", "symbolize", "-i", f.name, "-d", str(s.resolve()))
    Path(f.name).unlink()
    how = "flutter symbolize"
    if code or not re.search(r"\.dart[: ]\d+", out):
        out, how = by_address(s)
    text = out
    print(f"symbolized with {s.name} ({how})")

# ---- the error -----------------------------------------------------------
HINT = (
    (r"Null check operator used on a null value", "a value with ! was null: ask where it comes from, do not only remove the !"),
    (r"type '(.+?)' is not a subtype of type '(.+?)'", "the API sent another type than the model expects: compare with a real response (api-sync)"),
    (r"setState\(\) called after dispose|Looking up a deactivated widget|used after being disposed|Cannot emit new states after calling close",
     "work finished after the screen closed: check mounted / isClosed after each await, or cancel it in dispose"),
    (r"RangeError|No element|Bad state: No element", "an empty or shorter list: decide what to show then"),
    (r"FormatException", "the text was not JSON, a number or a date: often an HTML error page from the server"),
    (r"LateInitializationError", "a late field was read before it was set: look at the order of the calls"),
    (r"SocketException|HandshakeException|TimeoutException|DioException", "the network failed: it has to be caught and shown, it is not a bug by itself"),
    (r"MissingPluginException", "the native side is missing: full rebuild, or a background isolate without the plugin"),
    (r"OutOfMemoryError|EXC_RESOURCE", "memory: large images, or lists that keep growing"),
    (r"Stack Overflow", "a function or a build that calls itself"),
)
err = next((l.strip() for l in text.splitlines() if re.search(r"Exception|Error\b|Null check|is not a subtype|Bad state|setState\(\)|Looking up|Cannot emit|Fatal", l)
            and not re.match(r"\s*(#\d+|at )", l)), "")
print("\nerror:", err[:300] or "not found in the text: read the report's title")
for rx, h in HINT:
    if re.search(rx, text):
        print("usual cause:", h)
        break

# ---- frames --------------------------------------------------------------
FR = re.compile(rf"(?:package:{re.escape(name)}/|file://\S*?/lib/|(?<=\()/\S*?/lib/|(?<![\w/:])lib/)([\w/.\-]+\.dart)[: ]+(?:line )?(\d+)")
frames, total = [], 0
for l in text.splitlines():
    if re.search(r"\.dart|^\s*(#\d+|at )", l):
        total += 1
    m = FR.search(l)
    hit = (m.group(1), int(m.group(2))) if m else None
    if not m:  # Crashlytics writes the file name only: at User.fromJson(user.dart:6)
        b = re.search(r"\(([\w.]+\.dart):(\d+)", l)
        same = [q for q in (ROOT / "lib").rglob(b.group(1))] if b else []
        if len(same) == 1:
            hit = (str(same[0].relative_to(ROOT / "lib")), int(b.group(2)))
        elif same:
            print(f"{b.group(1)}:{b.group(2)} could be any of {len(same)} files with that name")
    if hit and hit[1] and hit not in frames:  # line 0 is code the compiler made
        frames.append(hit)
print(f"\n{len(frames)} frames in the app's code, {total} lines in the trace")
if not frames:
    native = re.findall(r"^\s*at ([\w.$]+)\(", text, re.M)[:5]
    print("No frame from lib/." + (" Native trace: " + " > ".join(native) if native else "") +
          "\nLook at the package in the top frames, its version, and at what the app passed to it.")
for i, (f, n) in enumerate(frames[:6]):
    p = ROOT / "lib" / f
    print(f"\n[{i + 1}] lib/{f}:{n}")
    if not p.is_file():
        print("    the file is not in this checkout: another version?")
        continue
    lines = p.read_text(encoding="utf-8", errors="ignore").splitlines()
    if n > len(lines):
        print(f"    the file has {len(lines)} lines only: another version")
        continue
    for k in range(max(1, n - 3), min(len(lines), n + 2) + 1):
        print(f"  {'>' if k == n else ' '} {k:>4} {lines[k - 1][:150]}")
    c, out = run("git", "log", "-3", "--format=%h %cd %s", "--date=short", "-s", f"-L{n},{n}:lib/{f}")
    if c == 0 and out:
        print("    last changes: " + " | ".join(o[:80] for o in out.splitlines()[:3]))
