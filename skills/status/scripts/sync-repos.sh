#!/usr/bin/env bash
# Sync the project's git repo(s) to their default branch, then print one status
# table and the last few commits per repo.
#
# Repos: the `repos` key of the project's Kit settings when set; else the project
# root itself if it is a git repo, otherwise every direct subdirectory that is one
# (multi-repo projects keep sibling repos under a root). The branch synced to is
# `base-branch.<repo>`, then `base-branch`, then the remote's default branch.
# Never touches a repo with uncommitted work: it is reported as DIRTY and left
# on its branch so the caller can ask what to do with it.
#
# Usage: bash <status skill dir>/scripts/sync-repos.sh [PROJECT_ROOT]
#   (PROJECT_ROOT defaults to the current directory)
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

ROOT="$(cd "${1:-$PWD}" && pwd)"
LOGS=""

# setting KEY [DEFAULT] — from the `yaml kit-settings` block in the project's entry file.
setting() {
  local f v k
  for f in "$ROOT/AGENTS.md" "$ROOT/CLAUDE.md" "$ROOT/GEMINI.md"; do
    [ -f "$f" ] || continue
    k="$(printf '%s' "$1" | sed 's/[.[\*^$/]/\\&/g')"
    v="$(awk '/^```yaml kit-settings[[:space:]]*$/{on=1;next} on&&/^```/{exit} on' "$f" |
      sed -n "s/^$k:[[:space:]]*//p" | sed 's/[[:space:]]#.*$//; s/[[:space:]]*$//' | head -n 1)"
    case "$v" in "<"*) v="" ;; esac
    [ -n "$v" ] && { printf '%s' "$v"; return; }
  done
  printf '%s' "${2:-}"
}

REPOS=""
for r in $(setting repos); do
  if [ "$r" = "." ]; then REPOS="$REPOS $ROOT"; else REPOS="$REPOS $ROOT/$r"; fi
done
if [ -z "$REPOS" ]; then
  if [ -e "$ROOT/.git" ]; then
    REPOS="$ROOT"
  else
    for d in "$ROOT"/*/; do [ -e "$d.git" ] && REPOS="$REPOS ${d%/}"; done
  fi
fi
[ -n "$REPOS" ] || { echo "no git repos found under $ROOT"; exit 1; }

printf '%-24s %-9s %-40s %s\n' "REPO" "RESULT" "DETAIL" "VS ORIGIN"

for dir in $REPOS; do
  repo="$(basename "$dir")"
  g() { git -C "$dir" "$@"; }

  g fetch --prune --quiet origin 2>/dev/null || true
  # The project's base branch (Kit settings), else the remote's default (main, master…), not assumed.
  default="$(setting "base-branch.$repo" "$(setting base-branch)")"
  if [ -z "$default" ]; then
    default="$(g symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)"
    default="${default#origin/}"
  fi
  [ -n "$default" ] || default="main"
  branch="$(g rev-parse --abbrev-ref HEAD)"
  changes="$(g status --porcelain | wc -l | tr -d ' ')"

  if [ "$changes" -gt 0 ]; then
    result="DIRTY"; detail="on $branch, $changes uncommitted change(s)"
  elif [ "$branch" = "$default" ]; then
    if err="$(g pull --ff-only --quiet 2>&1)"; then
      result="ok"; detail="on $default, pulled"
    else
      result="FAILED"; detail="pull: ${err%%$'\n'*}"
    fi
  else
    if err="$( { g checkout --quiet "$default" && g pull --ff-only --quiet; } 2>&1)"; then
      result="ok"; detail="switched $branch -> $default, pulled"
    else
      result="FAILED"; detail="switch/pull: ${err%%$'\n'*}"
    fi
  fi

  now="$(g rev-parse --abbrev-ref HEAD)"
  counts="$(g rev-list --left-right --count "$now...origin/$now" 2>/dev/null)"
  if [ -n "$counts" ]; then set -- $counts; vs="ahead $1, behind $2"; else vs="no upstream"; fi

  printf '%-24s %-9s %-40s %s\n' "$repo" "$result" "$detail" "$vs"
  LOGS="$LOGS
--- $repo ($now) ---
$(g log --oneline -5)"
done

printf '%s\n' "$LOGS"
