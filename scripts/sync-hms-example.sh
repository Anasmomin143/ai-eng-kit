#!/usr/bin/env bash
# sync-hms-example.sh — refresh examples/hms/ from the live HMS project root (or, with --to-root,
# the live root from examples/hms/).
#
# The HMS root (its entry file(s), .graphifyignore, docs/, and project skills) is not itself a git
# repo, so this kit's examples/hms/ is the versioned copy of it. Run after changing
# any of those, then commit the result in this repo. Run with --to-root after pulling
# a teammate's examples/hms changes, to bring them into the live root.
#
# Usage: scripts/sync-hms-example.sh [--to-root] [HMS_ROOT]
#   (HMS_ROOT defaults to this kit's parent directory)
set -euo pipefail

TO_ROOT=0
if [ "${1:-}" = "--to-root" ]; then TO_ROOT=1; shift; fi

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HMS_ROOT="${1:-$(dirname "$KIT_ROOT")}"
DEST="$KIT_ROOT/examples/hms"

[ -e "$HMS_ROOT/AGENTS.md" ] || [ -e "$HMS_ROOT/CLAUDE.md" ] ||
  { echo "error: no AGENTS.md or CLAUDE.md in $HMS_ROOT (is it the HMS root?)" >&2; exit 1; }
for src in "$HMS_ROOT/docs" "$HMS_ROOT/.claude/skills" "$DEST/docs" "$DEST/.claude/skills"; do
  [ -e "$src" ] || { echo "error: $src not found (is $HMS_ROOT the HMS root?)" >&2; exit 1; }
done

# One file list, either direction.
if [ "$TO_ROOT" = 1 ]; then FROM="$DEST"; TO="$HMS_ROOT"; else FROM="$HMS_ROOT"; TO="$DEST"; fi
CHANGES="$(mktemp)"
trap 'rm -f "$CHANGES"' EXIT

# Entry files and the root .graphifyignore: mirror whichever the source has, and drop one it no
# longer has.
for f in AGENTS.md CLAUDE.md GEMINI.md .graphifyignore; do
  if [ -e "$FROM/$f" ]; then
    rsync -ai "$FROM/$f" "$TO/$f" >>"$CHANGES"
  elif [ -e "$TO/$f" ]; then
    rm -f "$TO/$f"; echo "*deleting $f" >>"$CHANGES"
  fi
done

mkdir -p "$TO/.claude"
# --delete only inside each mirrored target, so removals carry over.
rsync -ai --delete "$FROM/docs/" "$TO/docs/" | sed 's|^\([^ ]*\)  *|\1 docs/|' >>"$CHANGES"
rsync -ai --delete "$FROM/.claude/skills/" "$TO/.claude/skills/" | sed 's|^\([^ ]*\)  *|\1 .claude/skills/|' >>"$CHANGES"
# Cross-agent project skills, when the source keeps a real .agents/skills directory.
if [ -d "$FROM/.agents/skills" ] && [ ! -L "$FROM/.agents/skills" ]; then
  mkdir -p "$TO/.agents"
  rsync -ai --delete "$FROM/.agents/skills/" "$TO/.agents/skills/" | sed 's|^\([^ ]*\)  *|\1 .agents/skills/|' >>"$CHANGES"
fi

if [ "$TO_ROOT" = 1 ]; then
  echo "HMS root refreshed from examples/hms"
  # Changed or deleted entries (rsync itemize: '>f…' = file sent, '*deleting' = removed).
  grep -E '^(>f|cL|\*deleting)' "$CHANGES" | sed 's/^/  /' || echo "  (no changes)"
else
  echo "examples/hms refreshed from $HMS_ROOT"
  git -C "$KIT_ROOT" status --short -- examples/hms | sed 's/^/  /'
fi
