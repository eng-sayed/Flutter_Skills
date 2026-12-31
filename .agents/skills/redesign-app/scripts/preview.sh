#!/usr/bin/env bash
# preview.sh <app-dir> <mode> [name-regexp]
# mode: ar-light | ar-dark | en-light | en-dark
# Renders the screens into build/preview/<mode> and prints what is wrong.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
cd "$1" || exit 1
mode="$2"
log="build/preview/$mode.log"
mkdir -p build/preview
[[ -z "${3:-}" ]] && rm -rf "build/preview/$mode"
# --enable-impeller: only Impeller draws backdrop shaders (Liquid Glass).
"$here/nonet.sh" flutter test --no-pub --enable-impeller --dart-define=ONLY="${3:-}" \
  test/preview/"${mode/-/_}"_{0,1,2}_test.dart > "$log" 2>&1
code=$?
grep -aE "^(ISSUE|MISSING)|dart:[0-9:]+ Error:|Failed to load|\[E\]" "$log" | sort -u | cut -c1-260
echo "$(find "build/preview/$mode" -name '*.png' 2>/dev/null | wc -l | tr -d ' ') screens, exit $code, log $log"
exit $code
