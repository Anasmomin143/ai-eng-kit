#!/usr/bin/env bash
# Sync the project's git repo(s) to their default branch, then print one status
# table and the last few commits per repo.
#
# Repos: the project root itself if it is a git repo, otherwise every direct
# subdirectory that is one (multi-repo projects keep sibling repos under a root).
# Never touches a repo with uncommitted work: it is reported as DIRTY and left
# on its branch so the caller can ask what to do with it.
#
# Usage: bash <status skill dir>/scripts/sync-repos.sh [PROJECT_ROOT]
#   (PROJECT_ROOT defaults to the current directory)
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

ROOT="${1:-$PWD}"
LOGS=""

if [ -d "$ROOT/.git" ]; then
  REPOS="$ROOT"
else
  REPOS=""
  for d in "$ROOT"/*/; do [ -d "$d.git" ] && REPOS="$REPOS ${d%/}"; done
fi
[ -n "$REPOS" ] || { echo "no git repos found under $ROOT"; exit 1; }

printf '%-24s %-9s %-40s %s\n' "REPO" "RESULT" "DETAIL" "VS ORIGIN"

for dir in $REPOS; do
  repo="$(basename "$dir")"
  g() { git -C "$dir" "$@"; }

  g fetch --prune --quiet origin 2>/dev/null || true
  # Default branch from the remote (main, master, develop…), not assumed.
  default="$(g symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)"
  default="${default#origin/}"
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
