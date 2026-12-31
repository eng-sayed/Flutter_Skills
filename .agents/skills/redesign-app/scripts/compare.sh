#!/usr/bin/env bash
# compare.sh <app-dir> <base-copy-dir> [back|act] [name-regexp]
# Runs the same probe on both versions at once and prints every difference.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
app="$(cd "$1" && pwd)"; base="$(cd "$2" && pwd)"; kind="${3:-back}"; only="${4:-}"
tag="$(echo "$kind" | tr '[:lower:]' '[:upper:]')"
run() {
  cd "$1" || exit 1
  mkdir -p build/preview
  "$here/nonet.sh" flutter test --no-pub --dart-define=ONLY="$only" \
    test/preview/"${kind}"_[0-9]_test.dart > "build/preview/$kind.log" 2>&1
  grep -aE "dart:[0-9:]+ Error:|Failed to load|PROBE-ERROR" "build/preview/$kind.log" | sort -u | cut -c1-200
  grep -a "^$tag " "build/preview/$kind.log" | sort -u > "build/preview/$kind.txt"
}
run "$app" & a=$!
run "$base" & b=$!
wait $a $b
python3 -I "$here/diff_probe.py" "$base/build/preview/$kind.txt" "$app/build/preview/$kind.txt"
