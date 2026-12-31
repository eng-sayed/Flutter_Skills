#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
SRC="$ROOT/.agents/skills"
if [[ ! -d "$SRC" ]]; then
  echo "missing $SRC" >&2
  exit 1
fi

DESTS=(
  "$HOME/.agents/skills"
  "$HOME/.cursor/skills"
  "$HOME/.claude/skills"
  "$HOME/.codex/skills"
)

for dest in "${DESTS[@]}"; do
  mkdir -p "$dest"
  for skill in "$SRC"/*; do
    [[ -d "$skill" ]] || continue
    name="$(basename "$skill")"
    target="$dest/$name"
    if [[ -L "$target" ]]; then
      rm "$target"
    elif [[ -e "$target" ]]; then
      # A real folder may hold local edits: keep it, outside the skills folder
      # so the tool does not load it twice.
      backup="$HOME/.skills-backup/$(date +%Y%m%d-%H%M%S)$(echo "${dest#"$HOME"}" | tr / -)"
      mkdir -p "$backup"
      mv "$target" "$backup/$name"
      echo "kept your own $name in $backup"
    fi
    ln -sfn "$skill" "$target"
    echo "linked $name → $target"
  done
done

if [[ -f "$SRC/storeshots/setup.sh" ]]; then
  bash "$SRC/storeshots/setup.sh"
fi

echo
echo "OK. Restart Cursor / Claude Code / Codex."
echo "Skills: $(ls -1 "$SRC" | paste -sd ' ' -)"
