#!/usr/bin/env bash
# sync-hms-example.sh — refresh examples/hms/ from the live HMS project root.
#
# The HMS root (its entry file(s), docs/, and project skills) is not itself a git
# repo, so this kit's examples/hms/ is the versioned copy of it. Run after changing
# any of those, then commit the result in this repo.
#
# Usage: scripts/sync-hms-example.sh [HMS_ROOT]
#   (HMS_ROOT defaults to this kit's parent directory)
set -euo pipefail

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HMS_ROOT="${1:-$(dirname "$KIT_ROOT")}"
DEST="$KIT_ROOT/examples/hms"

[ -e "$HMS_ROOT/AGENTS.md" ] || [ -e "$HMS_ROOT/CLAUDE.md" ] ||
  { echo "error: no AGENTS.md or CLAUDE.md in $HMS_ROOT (is it the HMS root?)" >&2; exit 1; }
for src in "$HMS_ROOT/docs" "$HMS_ROOT/.claude/skills"; do
  [ -e "$src" ] || { echo "error: $src not found (is $HMS_ROOT the HMS root?)" >&2; exit 1; }
done

# Entry files: mirror whichever the root has, and drop one it no longer has.
for f in AGENTS.md CLAUDE.md GEMINI.md; do
  if [ -e "$HMS_ROOT/$f" ]; then rsync -a "$HMS_ROOT/$f" "$DEST/$f"; else rm -f "$DEST/$f"; fi
done

mkdir -p "$DEST/.claude"
# --delete only inside each mirrored target, so removals in HMS carry over.
rsync -a --delete "$HMS_ROOT/docs/" "$DEST/docs/"
rsync -a --delete "$HMS_ROOT/.claude/skills/" "$DEST/.claude/skills/"
# Cross-agent project skills, when the root keeps a real .agents/skills directory.
if [ -d "$HMS_ROOT/.agents/skills" ] && [ ! -L "$HMS_ROOT/.agents/skills" ]; then
  mkdir -p "$DEST/.agents"
  rsync -a --delete "$HMS_ROOT/.agents/skills/" "$DEST/.agents/skills/"
fi

echo "examples/hms refreshed from $HMS_ROOT"
git -C "$KIT_ROOT" status --short -- examples/hms | sed 's/^/  /'
