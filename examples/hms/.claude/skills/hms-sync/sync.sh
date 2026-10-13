#!/usr/bin/env bash
# Sync everything HMS in one call:
#   1. every git repo under the HMS root to its default branch, pulled (hms-status/sync-repos.sh;
#      dirty repos are left alone and reported),
#   2. the kit's examples/hms copy of the HMS root, in whichever direction changed:
#      root edited -> copy into the kit; teammates' kit commits pulled -> copy into the root;
#      both -> CONFLICT, nothing copied,
#   3. merged PRs (last 14 days) whose work never reached the default branch (a stacked PR merged
#      into a branch that had already merged).
#
# Usage: bash .claude/skills/hms-sync/sync.sh [HMS_ROOT]
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

ROOT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)}"
KIT="$ROOT/ai-engineering-kit"
EX="$KIT/examples/hms"
SYNC_EXAMPLE="$KIT/scripts/sync-hms-example.sh"

# Root vs kit example, one line per difference (same comparison as sync-repos.sh).
drift_list() {
  {
    for f in AGENTS.md CLAUDE.md GEMINI.md .graphifyignore; do
      [ -e "$ROOT/$f" ] || [ -e "$EX/$f" ] || continue   # absent on both sides: nothing to compare
      diff -q "$ROOT/$f" "$EX/$f"
    done
    diff -rq "$ROOT/docs" "$EX/docs"
    diff -rq "$ROOT/.claude/skills" "$EX/.claude/skills"
  } 2>&1 | sed "s|$ROOT/||g"
}
indent() { sed -n '1,25p' | sed 's/^/  /'; }

# ---- before: where the kit and the root stand -------------------------------------------------
have_kit=0
[ -d "$KIT/.git" ] && [ -d "$EX" ] && have_kit=1
old=""
kit_dirty=""
drift=""
if [ "$have_kit" = 1 ]; then
  old="$(git -C "$KIT" rev-parse HEAD)"
  kit_dirty="$(git -C "$KIT" status --porcelain)"
  drift="$(drift_list)"
fi

# ---- 1. repos -----------------------------------------------------------------------------------
echo "== repos"
HMS_SYNC_SKIP_KIT=1 bash "$ROOT/.claude/skills/hms-status/sync-repos.sh" "$ROOT"

# ---- 2. kit example -----------------------------------------------------------------------------
echo
echo "== kit example (ai-engineering-kit/examples/hms <-> HMS root)"
if [ "$have_kit" = 0 ]; then
  echo "skipped: no ai-engineering-kit checkout with examples/hms"
elif [ -n "$kit_dirty" ]; then
  if [ -z "$drift" ]; then
    echo "KIT DIRTY: uncommitted changes, and they match the HMS root (a sync not committed yet)."
  else
    echo "KIT DIRTY: uncommitted changes, and the HMS root differs too. Nothing copied."
  fi
  echo "$kit_dirty" | indent
else
  new="$(git -C "$KIT" rev-parse HEAD)"
  upstream=""
  [ "$old" != "$new" ] && upstream="$(git -C "$KIT" diff --name-only "$old" "$new" -- examples/hms)"
  if [ -z "$upstream" ] && [ -z "$drift" ]; then
    echo "in sync"
  elif [ -z "$upstream" ]; then
    echo "ROOT -> KIT: the HMS root changed; copying it into the kit (left uncommitted)"
    bash "$SYNC_EXAMPLE" "$ROOT"
  elif [ -z "$drift" ]; then
    echo "KIT -> ROOT: the pull brought examples/hms changes; copying them into the HMS root"
    echo "$upstream" | sed 's|^examples/hms/||' | indent
    bash "$SYNC_EXAMPLE" --to-root "$ROOT"
  else
    echo "CONFLICT: the pull changed examples/hms AND the HMS root has local changes. Nothing copied."
    echo "pulled (examples/hms):"
    echo "$upstream" | sed 's|^examples/hms/||' | indent
    echo "local (HMS root vs the kit before the pull):"
    echo "$drift" | indent
  fi
fi

# ---- 3. stranded merges -------------------------------------------------------------------------
echo
echo "== merged PRs that never reached the default branch (last 14 days)"
since="$(date -v-14d +%Y-%m-%d 2>/dev/null || date -d '14 days ago' +%Y-%m-%d)"
found=0
for dir in "$ROOT"/*/; do
  dir="${dir%/}"
  [ -d "$dir/.git" ] || continue
  repo="$(basename "$dir")"
  slug="$(git -C "$dir" remote get-url origin 2>/dev/null | sed -E 's#^.*github\.com[:/]##; s#\.git$##')"
  [ -n "$slug" ] || continue
  default="$(git -C "$dir" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)"
  default="${default#origin/}"
  [ -n "$default" ] || default="main"
  git -C "$dir" rev-parse --verify --quiet origin/develop >/dev/null && default="develop"
  # A release PR (head = the default branch) leaves its merge commit only on main; its work is already
  # on the default branch, so it is not stranded.
  if ! prs="$(gh pr list --repo "$slug" --state merged --search "merged:>=$since" --limit 100 \
    --json number,title,baseRefName,headRefName,mergeCommit \
    --jq ".[] | select(.baseRefName != \"$default\" and .headRefName != \"$default\") | \"\(.number) \(.mergeCommit.oid) \(.baseRefName) \(.title)\"" 2>&1)"; then
    echo "skipped $repo: gh failed (${prs%%$'\n'*})"
    continue
  fi
  while read -r n oid base title; do
    [ -n "$n" ] || continue
    # Anything reachable from origin/<default> was fetched; an unknown or non-ancestor commit is not on it.
    git -C "$dir" merge-base --is-ancestor "$oid" "origin/$default" 2>/dev/null && continue
    echo "STRANDED $repo#$n (merged into $base, not on $default): $title"
    found=1
  done <<EOF
$prs
EOF
done
[ "$found" = 0 ] && echo "none"
exit 0
