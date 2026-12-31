#!/usr/bin/env bash
# sheet.sh <png-dir> <out.png> [columns] [name-prefix …]
# One picture of many screens, to compare them at a glance. Needs ffmpeg.
# Keep it to about 14 screens: small thumbnails hide the faults.
set -euo pipefail
dir="$1"; out="$2"; cols="${3:-7}"; shift $(( $# < 3 ? $# : 3 ))
files=()
for prefix in "${@:-}"; do
  for f in "$dir/$prefix"*.png; do [[ -f "$f" ]] && files+=("$f"); done
done
n=${#files[@]}
(( n > 0 )) || { echo "no pictures in $dir" >&2; exit 1; }
if (( n == 1 )); then cp "${files[0]}" "$out"; exit; fi
in=(); scale=""; names=""; layout=""
for ((i = 0; i < n; i++)); do
  in+=(-i "${files[i]}")
  scale+="[$i:v]scale=380:826,pad=390:836:5:5:gray[v$i];"
  names+="[v$i]"
  layout+="$((i % cols * 390))_$((i / cols * 836))|"
done
ffmpeg -y -loglevel error "${in[@]}" -filter_complex \
  "$scale${names}xstack=inputs=$n:layout=${layout%|}:fill=gray[o]" -map "[o]" -frames:v 1 "$out"
echo "$out ($n screens)"
