#!/bin/bash
# usage: check.sh <project-dir> [log-dir]   (never commits or pushes)
export LANG=en_US.UTF-8 GRADLE_OPTS="-Dorg.gradle.daemon=false"
S=$(cd "$(dirname "$0")" && pwd); O=${2:-$(mktemp -d)}; mkdir -p "$O"; cd "$1" || exit 1; echo "logs: $O"
step(){ n=$1; shift; "$@" > "$O/$n.log" 2>&1; echo "$n=$?"; }
step pubget flutter pub get
step analyze flutter analyze --no-fatal-infos --no-fatal-warnings
grep -E "^ *error " "$O/analyze.log" | head -20
grep -cE "^ *warning " "$O/analyze.log"
step test flutter test
tail -3 "$O/test.log"
step apk flutter build apk --release
if grep -q "lintVital" "$O/apk.log" && grep -q "What went wrong" "$O/apk.log"; then python3 "$S/lintfix.py"; step apk flutter build apk --release; fi
grep -E "Built|FAILURE|What went wrong" -A4 "$O/apk.log" | head -30
step ios flutter build ios --simulator --debug
grep -E "Built|Error|error:|Failed" "$O/ios.log" | head -30
git status --short
df -h . | tail -1
