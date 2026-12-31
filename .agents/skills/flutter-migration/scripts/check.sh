#!/bin/bash
# usage: check.sh <project-dir> [log-dir]   (never commits or pushes; exits 1 if any step failed)
export LANG=en_US.UTF-8 GRADLE_OPTS="-Dorg.gradle.daemon=false"
S=$(cd "$(dirname "$0")" && pwd)
O=${2:-$(mktemp -d)}; mkdir -p "$O" && O=$(cd "$O" && pwd) || exit 1
cd "$1" || exit 1
echo "logs: $O"; FAILED=0
step(){ n=$1; shift; "$@" > "$O/$n.log" 2>&1; r=$?; echo "$n=$r"; return $r; }
tests(){ grep -oE "\+[0-9]+( ~[0-9]+)?( -[0-9]+)?:" "$1" | tail -1 | grep . || echo "no result, read the log"; }  # +passed ~skipped -failed
count(){ grep -cE "^ *$1 " "$2"; }

step pubget flutter pub get || FAILED=1
step analyze flutter analyze --no-fatal-infos --no-fatal-warnings || FAILED=1
grep -E "^ *error " "$O/analyze.log" | head -20
for f in base-analyze analyze; do
  [ -f "$O/$f.log" ] && echo "$f: errors $(count error "$O/$f.log"), warnings $(count warning "$O/$f.log")"
done
if [ -d test ]; then step test flutter test || FAILED=1; else echo 'test: no test/ folder' | tee "$O/test.log"; fi
for f in base-test test; do [ -f "$O/$f.log" ] && echo "$f: $(tests "$O/$f.log")"; done
grep -E "\[E\]" "$O/test.log" | head -10

step apk flutter build apk --release; APK=$?
# Only a crash of the analyzer itself. "Lint found ..." is a real error in the app: fix it.
if [ $APK != 0 ] && grep -qE "Execution failed for task '[^']*:lintVitalAnalyze" "$O/apk.log" && ! grep -q "Lint found" "$O/apk.log"; then
  cp "$O/apk.log" "$O/apk-lint-crash.log"
  echo "WORKAROUND: lintVital analyzer crashed, disabling lintVital (tell the user; apk-lint-crash.log)"
  python3 "$S/lintfix.py" && { step apk flutter build apk --release; APK=$?; }
fi
[ $APK = 0 ] || FAILED=1
grep -E "Built|FAILURE|What went wrong" -A4 "$O/apk.log" | head -30

if [ -d ios ]; then
  if command -v xcodebuild >/dev/null; then
    step ios flutter build ios --simulator --debug || FAILED=1
    grep -E "Built|Error|error:|Failed|UIScene" "$O/ios.log" | head -30
    python3 "$S/ios27.py" --check || FAILED=1
    SDK=$(xcrun --sdk iphonesimulator --show-sdk-version 2>/dev/null)
    if [ "${SDK%%.*}" -ge 27 ] 2>/dev/null; then echo "ios27: built with SDK $SDK. Still launch it on an iOS 27 simulator"
    else echo "ios27: NOT VERIFIED, built with SDK ${SDK:-unknown}. Needs Xcode 27"; fi
  else
    python3 "$S/ios27.py" --check || FAILED=1
    echo "ios: NOT VERIFIED (no Xcode on this machine)"
  fi
fi
git status --short
df -h . | tail -1
[ $FAILED = 0 ] && echo "RESULT: all steps passed" || echo "RESULT: something failed, see above"
exit $FAILED
