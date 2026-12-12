#!/usr/bin/env bash
# sync.sh — sync every project repo in one call:
#   1. each repo to its base branch, pulled (sync-repos.sh; dirty repos are left alone and reported),
#   2. merged PRs (last 14 days) whose work never reached the base branch (a stacked PR merged into
#      a branch that had already merged).
#
# Usage: bash <skill dir>/scripts/sync.sh [PROJECT_ROOT]   (default: the current directory)
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${1:-$PWD}" && pwd)"

# setting KEY [DEFAULT] — a value from the project's `yaml kit-settings` block, or DEFAULT.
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

echo "== repos"
bash "$HERE/sync-repos.sh" "$ROOT"

echo
echo "== merged PRs that never reached the base branch (last 14 days)"
if ! command -v gh >/dev/null 2>&1; then echo "skipped: gh is not installed"; exit 0; fi
since="$(date -v-14d +%Y-%m-%d 2>/dev/null || date -d '14 days ago' +%Y-%m-%d)"

REPOS="$(setting repos)"
if [ -z "$REPOS" ]; then
  if [ -e "$ROOT/.git" ]; then REPOS="."
  else for d in "$ROOT"/*/; do [ -e "$d.git" ] && REPOS="$REPOS $(basename "$d")"; done; fi
fi

found=0
for repo in $REPOS; do
  dir="$ROOT/$repo"; [ "$repo" = "." ] && dir="$ROOT"
  [ -e "$dir/.git" ] || continue
  url="$(git -C "$dir" remote get-url origin 2>/dev/null)"
  case "$url" in *github.com[:/]*) ;; *) echo "skipped $repo: origin is not on GitHub"; continue ;; esac
  slug="$(printf '%s' "$url" | sed -E 's#^.*github\.com[:/]##; s#\.git$##; s#/$##')"
  [ -n "$slug" ] || continue
  base="$(setting "base-branch.$repo" "$(setting base-branch)")"
  [ -n "$base" ] || base="$(git -C "$dir" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##')"
  [ -n "$base" ] || base=main
  rel="$(setting release.branch none)"
  # A release PR (head = the base branch) leaves its merge commit only on the release branch; its
  # work is already on the base branch, so it is not stranded. Nor is a PR into the release branch.
  if ! prs="$(gh pr list --repo "$slug" --state merged --search "merged:>=$since" --limit 100 \
    --json number,title,baseRefName,headRefName,mergeCommit \
    --jq ".[] | select(.baseRefName != \"$base\" and .baseRefName != \"$rel\" and .headRefName != \"$base\") | \"\(.number) \(.mergeCommit.oid) \(.baseRefName) \(.title)\"" 2>&1)"; then
    echo "skipped $repo: gh failed (${prs%%$'\n'*})"
    continue
  fi
  while read -r n oid b title; do
    [ -n "$n" ] || continue
    git -C "$dir" merge-base --is-ancestor "$oid" "origin/$base" 2>/dev/null && continue
    echo "STRANDED $repo#$n (merged into $b, not on $base): $title"
    found=1
  done <<EOF
$prs
EOF
done
[ "$found" = 0 ] && echo "none"
exit 0
