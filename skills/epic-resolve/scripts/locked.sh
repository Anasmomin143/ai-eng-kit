#!/usr/bin/env bash
# locked.sh — run an install, test or verify command only when no other worker is running one, so
# parallel workers never run two test suites at once on the same machine (ports, databases, CPU).
#
#   bash <skill dir>/scripts/locked.sh <command...>
#
# The lock is a directory under the project's worktrees folder (mkdir is atomic everywhere). A lock
# older than 45 minutes is a crashed run and is taken over. Exits with the command's own status.
# Set KIT_ROOT to the project root when not running from it.
set -uo pipefail

[ $# -gt 0 ] || { echo "usage: locked.sh <command...>" >&2; exit 2; }
ROOT="${KIT_ROOT:-$PWD}"
DIR="$ROOT/.worktrees"
for f in "$ROOT/AGENTS.md" "$ROOT/CLAUDE.md" "$ROOT/GEMINI.md"; do
  [ -f "$f" ] || continue
  v="$(awk '/^```yaml kit-settings[[:space:]]*$/{on=1;next} on&&/^```/{exit} on' "$f" |
    sed -n 's/^worktrees\.dir:[[:space:]]*//p' | sed 's/[[:space:]]#.*$//; s/[[:space:]]*$//' | head -n 1)"
  case "$v" in ''|"<"*) ;; *) DIR="$ROOT/$v"; break ;; esac
done
LOCK="$DIR/.test-lock"
mkdir -p "$DIR"

said=0
until mkdir "$LOCK" 2>/dev/null; do
  if [ -n "$(find "$LOCK" -maxdepth 0 -mmin +45 2>/dev/null)" ]; then
    echo "lock: stale (over 45 min), taking it over"; rm -rf "$LOCK"; continue
  fi
  [ "$said" = 1 ] || { echo "lock: another test run is in progress ($(cat "$LOCK/owner" 2>/dev/null)), waiting"; said=1; }
  sleep 15
done
trap 'rm -rf "$LOCK"' EXIT
echo "$*" > "$LOCK/owner"
"$@"
