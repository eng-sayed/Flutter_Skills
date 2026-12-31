#!/usr/bin/env bash
# film.sh <app-dir> <out.mp4> [segment …]
# Films test/preview/tour_test.dart and joins the segments. Needs ffmpeg and
# about 1 GB of free disk. Segments run one after another: each one is heavy.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
app="$(cd "$1" && pwd)"
out="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"; shift 2
segments=("$@"); (( $# > 0 )) || segments=(ar-light ar-dark en-light)
cd "$app"; mkdir -p build/preview/film
list=build/preview/film/list.txt; : > "$list"
for s in "${segments[@]}"; do
  part="$app/build/preview/film/$s.mp4"; log="build/preview/film/$s.log"
  "$here/nonet.sh" flutter test --no-pub --enable-impeller --dart-define=SEG="$s" \
    --dart-define=OUT="$part" test/preview/tour_test.dart > "$log" 2>&1 \
    || { tail -20 "$log"; exit 1; }
  grep -aE "^(FILM|MISS|ISSUE)" "$log" | sort -u | cut -c1-240 || true
  echo "file '$part'" >> "$list"
done
ffmpeg -y -loglevel error -f concat -safe 0 -i "$list" -c copy "$out"
ls -lh "$out"
