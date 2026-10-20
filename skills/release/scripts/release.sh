#!/usr/bin/env bash
# release.sh — the facts for a promote PR (head: base-branch, base: release.branch) in each repo.
# Read-only: fetches, never pushes, edits, or opens anything.
#
# Usage (run from the project root, or pass --root):
#   bash <release skill dir>/scripts/release.sh [--root DIR] [repo...]   (default: every repo)
#
# Branches come from the project's Kit settings: `base-branch` (per repo: `base-branch.<repo>`) is
# what gets promoted, `release.branch` is where it goes. Repos come from `repos`, else the root
# itself if it is a git repo, else every direct subfolder that is one. GitHub owner/name comes from
# each repo's origin remote.
#
# Prints per repo with a difference: the open release PR (if any), the PRs merged since the last
# release with the issues each one names, commits pushed without a PR, the state of every named
# issue, new migrations, env-example and dependency changes, and commits on the release branch that
# the base branch is missing (a hotfix that must be merged back).
# Exit: 0 reported · 2 no release flow configured / usage
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

ROOT="$PWD" ONLY=""
while [ $# -gt 0 ]; do
  case "$1" in
    --root) ROOT="${2:?--root needs a directory}"; shift ;;
    -h|--help) sed -n '2,/^# (bash/p' "${BASH_SOURCE[0]}" | sed -e 's/^# \{0,1\}//' -e '$d'; exit 0 ;;
    *) ONLY="$ONLY $1" ;;
  esac
  shift
done
ROOT="$(cd "$ROOT" 2>/dev/null && pwd)" || { echo "error: no such directory" >&2; exit 2; }

block() {
  local f
  for f in "$ROOT/AGENTS.md" "$ROOT/CLAUDE.md" "$ROOT/GEMINI.md"; do
    [ -f "$f" ] || continue
    awk '/^```yaml kit-settings[[:space:]]*$/{on=1;next} on&&/^```/{exit} on' "$f"
  done
}
setting() {
  local k v
  k="$(printf '%s' "$1" | sed 's/[.[\*^$/]/\\&/g')"
  v="$(block | sed -n "s/^$k:[[:space:]]*//p" | sed 's/[[:space:]]#.*$//; s/[[:space:]]*$//' | head -n 1)"
  case "$v" in "<"*) v="" ;; esac
  printf '%s' "${v:-${2:-}}"
}

REL="$(setting release.branch none)"
if [ "$REL" = "none" ]; then
  echo "no release flow: release.branch is not set in the Kit settings (merging to the base branch is the release)"
  exit 2
fi

if [ -n "$ONLY" ]; then REPOS="$ONLY"
else
  REPOS="$(setting repos)"
  if [ -z "$REPOS" ]; then
    if [ -e "$ROOT/.git" ]; then REPOS="."
    else for d in "$ROOT"/*/; do [ -e "$d.git" ] && REPOS="$REPOS $(basename "$d")"; done; fi
  fi
fi
TICKETS="$(setting tickets.repo per-repo)"

# PR body references to issues: Closes / Fixes / Resolves / Part of [owner/repo]#n.
# No backslashes: this sits inside a jq string literal.
REF='(?i)(?:close[sd]?|fix(?:e[sd])?|resolve[sd]?|part of) +(?:[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)?#[0-9]+'
has_gh=0; command -v gh >/dev/null 2>&1 && has_gh=1
[ "$has_gh" = 1 ] || echo "note: gh is not installed; PRs and issues are not looked up"

for r in $REPOS; do
  dir="$ROOT/$r"; [ "$r" = "." ] && dir="$ROOT"
  echo "== $r"
  [ -e "$dir/.git" ] || { echo "not a git repo"; continue; }
  g() { git -C "$dir" "$@"; }
  slug="$(g remote get-url origin 2>/dev/null | sed -n 's#.*github\.com[:/]\([^/]*/[^/]*\)$#\1#p' | sed 's/\.git$//')"
  BASE="$(setting "base-branch.$r" "$(setting base-branch)")"
  [ -n "$BASE" ] || { BASE="$(g symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)"; BASE="${BASE#origin/}"; }
  if [ "$BASE" = "$REL" ]; then echo "base branch is the release branch ($REL): nothing to promote"; continue; fi
  g fetch origin "$REL" "$BASE" --quiet 2>/dev/null || { echo "fetch failed (does origin have $REL and $BASE?)"; continue; }
  echo "promote: $BASE -> $REL${slug:+   ($slug)}"
  if g diff --quiet "origin/$REL" "origin/$BASE"; then echo "no changes"; continue; fi

  if [ "$has_gh" = 1 ] && [ -n "$slug" ]; then
    echo "open release PR: $(gh pr list --repo "$slug" --base "$REL" --head "$BASE" --state open --json url --jq '.[0].url // "none"' 2>/dev/null)"
  fi

  echo "-- included PRs (with the issues each one names)"
  refs=""
  for n in $(g log --merges --first-parent --pretty=%s "origin/$REL..origin/$BASE" |
    sed -n 's/^Merge pull request #\([0-9]*\) .*/\1/p'); do
    if [ "$has_gh" = 1 ] && [ -n "$slug" ]; then
      gh pr view "$n" --repo "$slug" --json number,title --jq '"#\(.number) \(.title)"' 2>/dev/null || echo "#$n"
      found="$(gh pr view "$n" --repo "$slug" --json body --jq "[.body | scan(\"$REF\")] | unique | .[]" 2>/dev/null)"
      [ -n "$found" ] && echo "$found" | sed 's/^/   /'
      refs="$refs
$found"
    else
      echo "#$n"
    fi
  done
  # Squash-merged PRs leave "(#123)" in the subject instead of a merge commit.
  g log --no-merges --first-parent --pretty='%h %s' "origin/$REL..origin/$BASE" | grep -E '\(#[0-9]+\)$' | sed 's/^/squash: /'

  echo "-- commits pushed to $BASE without a PR"
  g log --no-merges --first-parent --pretty='%h %s' "origin/$REL..origin/$BASE" | grep -vE '\(#[0-9]+\)$'

  if [ "$has_gh" = 1 ] && [ -n "$slug" ]; then
    echo "-- issues named above"
    # "#62" alone means this repo, or the tickets repo when the project keeps tickets in one place.
    home="$slug"; [ "$TICKETS" != "per-repo" ] && home="$TICKETS"
    echo "$refs" | grep -oE '[A-Za-z0-9_./-]*#[0-9]+$' | sed "s|^#|$home#|" | sort -u | while read -r ref; do
      gh issue view "${ref#*#}" --repo "${ref%#*}" --json state,title \
        --jq "\"$ref [\(.state)] \(.title)\"" 2>/dev/null || echo "$ref [not an issue]"
    done
  fi

  mig="$(setting "release.migrations.$r")"
  if [ -z "$mig" ]; then
    for m in prisma/migrations migrations db/migrate alembic/versions drizzle src/migrations database/migrations; do
      [ -d "$dir/$m" ] && { mig="$m"; break; }
    done
  fi
  if [ -n "$mig" ]; then
    echo "-- new migrations ($mig)"
    g diff --name-only --diff-filter=A "origin/$REL" "origin/$BASE" -- "$mig" | sed 's#/[^/]*$##' | sort -u
  fi
  echo "-- env example changes"
  g diff "origin/$REL" "origin/$BASE" -- '.env.example' '.env.sample' '.env.template' | grep -E '^[+-][A-Za-z#]' | grep -vE '^(\+\+\+|---)'
  echo "-- dependency changes"
  g diff "origin/$REL" "origin/$BASE" -- package.json | grep -E '^[+-] +"[^"]+": "[~^0-9]'
  g diff --stat "origin/$REL" "origin/$BASE" -- pyproject.toml 'requirements*.txt' go.mod Cargo.toml Gemfile composer.json | sed '$d'
  echo "-- on $REL but not in $BASE (anything listed must be merged back into $BASE)"
  g log --no-merges --pretty='%h %s' "origin/$BASE..origin/$REL"
done
exit 0
