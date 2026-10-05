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
  g rev-parse --verify --quiet origin/develop >/dev/null && default="develop"
  branch="$(g rev-parse --abbrev-ref HEAD)"
  changes="$(g status --porcelain | wc -l | tr -d ' ')"

  # A pull across a commit that stops tracking a file deletes the local copy, even though it is
  # gitignored from then on (backend#34/webapp#21 did this to .env). Keep local env files across
  # the switch/pull and put back any that disappear.
  keep="$(mktemp -d)"
  for f in "$dir"/.env*; do
    [ -f "$f" ] && [ "${f##*/}" != ".env.example" ] && cp -p "$f" "$keep/"
  done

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

  restored=""
  for f in "$keep"/.env*; do
    [ -f "$f" ] || continue
    [ -e "$dir/${f##*/}" ] || { cp -p "$f" "$dir/"; restored="$restored ${f##*/}"; }
  done
  rm -rf "$keep"
  [ -n "$restored" ] && detail="$detail; restored$restored"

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
# (AGENTS.md + its CLAUDE.md/GEMINI.md shims, .graphifyignore, docs/, .claude/skills/), so flag when
# it lags behind.
# hms-sync (HMS_SYNC_SKIP_KIT=1) does its own, two-way, kit step.
KIT="$ROOT/ai-engineering-kit"
if [ -d "$KIT/examples/hms" ] && [ -z "${HMS_SYNC_SKIP_KIT:-}" ]; then
  drift=$(
    {
      for f in AGENTS.md CLAUDE.md GEMINI.md .graphifyignore; do
        [ -e "$ROOT/$f" ] || [ -e "$KIT/examples/hms/$f" ] || continue   # absent on both sides
        diff -q "$ROOT/$f" "$KIT/examples/hms/$f"
      done
      diff -rq "$ROOT/docs" "$KIT/examples/hms/docs"
      diff -rq "$ROOT/.claude/skills" "$KIT/examples/hms/.claude/skills"
    } 2>&1 | wc -l | tr -d ' '
  )
  echo
  if [ "$drift" -eq 0 ]; then
    echo "kit example: in sync with the HMS root"
  else
    echo "kit example: $drift difference(s) -> run /hms-sync (bash .claude/skills/hms-sync/sync.sh)"
  fi
fi
