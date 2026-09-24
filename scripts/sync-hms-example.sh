#!/usr/bin/env bash
# sync-hms-example.sh — refresh examples/hms/ from the live HMS project root.
#
# The HMS root (CLAUDE.md, docs/, .claude/skills/) is not itself a git repo, so
# this kit's examples/hms/ is the versioned copy of it. Run after changing any
# of those, then commit the result in this repo.
#
# Usage: scripts/sync-hms-example.sh [HMS_ROOT]
#   (HMS_ROOT defaults to this kit's parent directory)
set -euo pipefail

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HMS_ROOT="${1:-$(dirname "$KIT_ROOT")}"
DEST="$KIT_ROOT/examples/hms"

for src in "$HMS_ROOT/CLAUDE.md" "$HMS_ROOT/docs" "$HMS_ROOT/.claude/skills"; do
  [ -e "$src" ] || { echo "error: $src not found (is $HMS_ROOT the HMS root?)" >&2; exit 1; }
done

mkdir -p "$DEST/.claude"
# --delete only inside each mirrored target, so removals in HMS carry over.
rsync -a "$HMS_ROOT/CLAUDE.md" "$DEST/CLAUDE.md"
rsync -a --delete "$HMS_ROOT/docs/" "$DEST/docs/"
rsync -a --delete "$HMS_ROOT/.claude/skills/" "$DEST/.claude/skills/"

echo "examples/hms refreshed from $HMS_ROOT"
git -C "$KIT_ROOT" status --short -- examples/hms | sed 's/^/  /'
