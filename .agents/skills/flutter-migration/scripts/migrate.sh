#!/bin/bash
# usage: migrate.sh <project-dir> [log-dir]
# Guards, baseline, then the standard edits, then check.sh. Never commits or pushes.
# Runs once per project: after it, fix by hand and re-run check.sh.
# env: BASE_FLUTTER=/old/sdk/bin/flutter (baseline on the old SDK), MIN_FREE_GB (default 12)
S=$(cd "$(dirname "$0")" && pwd)
O=${2:-$(mktemp -d)}; mkdir -p "$O" && O=$(cd "$O" && pwd) || exit 1
cd "$1" || exit 1
stop(){ echo "STOP: $*"; exit 2; }
BRANCH=chore/flutter-migration

[ -f pubspec.yaml ] || stop "no pubspec.yaml here"
git rev-parse --verify -q HEAD >/dev/null || stop "not a git repo with a commit; there would be no way back"
DIRTY=$(git status --porcelain -- .) || stop "git status failed"
[ -z "$DIRTY" ] || [ "$(git symbolic-ref --short -q HEAD)" != "$BRANCH" ] || stop "already migrating on $BRANCH: fix by hand, then run check.sh"
[ -z "$DIRTY" ] || { echo "$DIRTY"; stop "uncommitted work above. Ask the user to commit or stash it first"; }
FREE=$(($(df -Pk . | awk 'NR==2{print $4}') / 1048576))
[ "$FREE" -ge "${MIN_FREE_GB:-12}" ] || stop "only ${FREE}G free, need ${MIN_FREE_GB:-12}G"
FROM=$(git symbolic-ref --short -q HEAD || git rev-parse HEAD)
if [ "$FROM" != "$BRANCH" ]; then
  git switch -q -c "$BRANCH" || stop "cannot create $BRANCH (left from an earlier run?)"
fi
echo "logs: $O"
echo "from: $FROM @ $(git rev-parse --short HEAD), now on $BRANCH" | tee "$O/start.txt"

echo "--- baseline (before any edit)"
B=${BASE_FLUTTER:-flutter}
LOCK=; git ls-files --error-unmatch pubspec.lock >/dev/null 2>&1 && LOCK=--enforce-lockfile
if "$B" pub get $LOCK > "$O/base-pubget.log" 2>&1; then
  "$B" analyze --no-pub --no-fatal-infos --no-fatal-warnings > "$O/base-analyze.log" 2>&1; echo "base-analyze=$?"
  [ -d test ] && { "$B" test --no-pub > "$O/base-test.log" 2>&1; echo "base-test=$?"; }
else
  echo "baseline NOT AVAILABLE: pub get fails on this SDK (base-pubget.log). Set BASE_FLUTTER to the old SDK, or say so in the report"
fi

echo "--- edits"
FAILED=0
run(){ python3 "$S/$1"; r=$?; [ $r = 0 ] || { echo "ATTENTION: $1 exit $r"; FAILED=1; }; }
run apply.py; run pickers.py; run fb.py; run ios27.py
FB=$(grep -oE '^  (firebase_core|firebase_remote_config|firebase_messaging):' pubspec.yaml | tr -d ' :')
if [ -n "$FB" ]; then
  flutter pub upgrade $FB > "$O/firebase-upgrade.log" 2>&1 && echo "firebase upgrade=0" ||
    { FAILED=1; echo "ATTENTION: firebase upgrade failed:"; tail -15 "$O/firebase-upgrade.log"; }
fi
[ -f lib/src/core/network/interceptors/auth_interceptor.dart ] && run fixtests.py

echo "--- check"
EDITS=$FAILED
"$S/check.sh" "$PWD" "$O" || FAILED=1
[ $EDITS = 0 ] || echo "RESULT: an edit step needs attention, see ATTENTION / MANUAL lines above"
exit $FAILED
