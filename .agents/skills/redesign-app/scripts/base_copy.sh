#!/usr/bin/env bash
# base_copy.sh <app-dir> <new-dir> [base-ref]
# Copy of the original app with the same preview files, for compare.sh.
set -euo pipefail
app="$(cd "$1" && pwd)"; dest="$2"; base="${3:-origin/main}"
[[ -e "$dest" ]] && { echo "STOP: $dest already exists" >&2; exit 1; }
mkdir -p "$dest"
git -C "$app" archive "$base" . | tar -x -C "$dest"
mkdir -p "$dest/test/preview"
cp -R "$app/test/preview/." "$dest/test/preview/"
cp "$dest/test/preview/hook_base.txt" "$dest/test/preview/hook.dart"
cd "$dest"
flutter pub get --offline > /dev/null 2>&1 || flutter pub get > /dev/null
echo "OK $dest ($base). Compile errors in test/preview are names that only the redesign has."
