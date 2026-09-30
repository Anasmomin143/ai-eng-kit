#!/usr/bin/env bash
# Sync every git repo under the HMS root to its default branch, then print one
# status table, the last few commits per repo, and whether the kit's HMS example
# has drifted from the live HMS docs/skills.
#
# Never touches a repo with uncommitted work: it is reported as DIRTY and left
# on its branch so the caller can ask what to do with it.
#
# Usage: bash .claude/skills/hms-status/sync-repos.sh [HMS_ROOT]
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

ROOT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
LOGS=""

printf '%-20s %-9s %-40s %s\n' "REPO" "RESULT" "DETAIL" "VS ORIGIN"

for dir in "$ROOT"/*/; do
  dir="${dir%/}"
  [ -d "$dir/.git" ] || continue
  repo="$(basename "$dir")"
  g() { git -C "$dir" "$@"; }

  g fetch --prune --quiet origin 2>/dev/null || true
  default="$(g symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)"
  default="${default#origin/}"
  [ -n "$default" ] || default="main"
  branch="$(g rev-parse --abbrev-ref HEAD)"
  changes="$(g status --porcelain | wc -l | tr -d ' ')"

  if [ "$changes" -gt 0 ]; then
    result="DIRTY"
    detail="on $branch, $changes uncommitted change(s)"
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
  if [ -n "$counts" ]; then
    set -- $counts
    vs="ahead $1, behind $2"
  else
    vs="no upstream"
  fi

  printf '%-20s %-9s %-40s %s\n' "$repo" "$result" "$detail" "$vs"
  LOGS="$LOGS
--- $repo ($now) ---
$(g log --oneline -5)"
done

printf '%s\n' "$LOGS"

# Kit drift: the kit's examples/hms is the only versioned copy of the HMS root
# (AGENTS.md + its CLAUDE.md/GEMINI.md shims, docs/, .claude/skills/), so flag when it lags behind.
KIT="$ROOT/ai-engineering-kit"
if [ -d "$KIT/examples/hms" ]; then
  drift=$(
    {
      for f in AGENTS.md CLAUDE.md GEMINI.md; do diff -q "$ROOT/$f" "$KIT/examples/hms/$f"; done
      diff -rq "$ROOT/docs" "$KIT/examples/hms/docs"
      diff -rq "$ROOT/.claude/skills" "$KIT/examples/hms/.claude/skills"
    } 2>&1 | wc -l | tr -d ' '
  )
  echo
  if [ "$drift" -eq 0 ]; then
    echo "kit example: in sync with the HMS root"
  else
    echo "kit example: $drift difference(s) -> run: bash ai-engineering-kit/scripts/sync-hms-example.sh"
  fi
fi
