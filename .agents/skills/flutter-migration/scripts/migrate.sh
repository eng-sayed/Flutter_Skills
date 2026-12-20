#!/bin/bash
# usage: migrate.sh <project-dir> [log-dir] : apply the standard edits, then check. Never commits or pushes.
S=$(cd "$(dirname "$0")" && pwd); cd "$1" || exit 1
[ -f pubspec.yaml ] || { echo "no pubspec.yaml here"; exit 1; }
echo "free: $(df -g . | awk 'NR==2{print $4}')G (need ~12G)"
python3 "$S/apply.py"; python3 "$S/pickers.py"; python3 "$S/fb.py"
flutter pub upgrade firebase_core firebase_remote_config firebase_messaging >/dev/null 2>&1
[ -f lib/src/core/network/interceptors/auth_interceptor.dart ] && python3 "$S/fixtests.py"
"$S/check.sh" "$PWD" "$2"
