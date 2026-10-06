#!/usr/bin/env bash
# Facts for a develop -> main release PR, per HMS repo. Read-only: fetches, never pushes or edits.
#
# Usage: bash .claude/skills/hms-release/release.sh [repo...]   (default: every HMS repo)
#
# Prints, per repo with a develop/main difference: the open release PR (if any), the PRs merged into
# develop since the last release with the issues each one names, commits pushed without a PR, the
# state of every named issue, new migrations, .env.example and dependency changes, and commits on
# main that develop is missing.
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

OWNER=appzad-org
cd "$(dirname "$0")/../../.." || exit 1
[ $# -gt 0 ] || set -- backend webapp roadmap ai-engineering-kit website

# No backslashes: this sits inside a jq string literal.
REF='(?i)(?:close[sd]?|fix(?:e[sd])?|resolve[sd]?|part of) +(?:appzad-org/[a-z-]+)?#[0-9]+'

for r in "$@"; do
  echo "== $r"
  [ -d "$r/.git" ] || { echo "not a git repo"; continue; }
  git -C "$r" fetch origin main develop --quiet || { echo "fetch failed"; continue; }
  if git -C "$r" diff --quiet origin/main origin/develop; then
    echo "no changes"
    continue
  fi

  echo "open release PR: $(gh pr list --repo "$OWNER/$r" --base main --head develop --state open --json url --jq '.[0].url // "none"')"

  echo "-- included PRs (with the issues each one names)"
  refs=""
  for n in $(git -C "$r" log --merges --first-parent --pretty=%s origin/main..origin/develop |
    sed -n 's/^Merge pull request #\([0-9]*\) .*/\1/p'); do
    gh pr view "$n" --repo "$OWNER/$r" --json number,title --jq '"#\(.number) \(.title)"'
    found=$(gh pr view "$n" --repo "$OWNER/$r" --json body --jq "[.body | scan(\"$REF\")] | unique | .[]")
    [ -n "$found" ] && echo "$found" | sed 's/^/   /'
    refs="$refs
$found"
  done

  echo "-- commits pushed to develop without a PR"
  git -C "$r" log --no-merges --first-parent --pretty='%h %s' origin/main..origin/develop

  echo "-- issues named above"
  # "#62" means this repo; "appzad-org/backend#62" names its own.
  echo "$refs" | grep -o '[a-z/-]*#[0-9]*$' | sed "s|^#|$OWNER/$r#|" | sort -u | while read -r ref; do
    gh issue view "${ref#*#}" --repo "${ref%#*}" --json state,title \
      --jq "\"$ref [\(.state)] \(.title)\"" 2>/dev/null || echo "$ref [not an issue]"
  done

  echo "-- new migrations"
  git -C "$r" diff --name-only --diff-filter=A origin/main origin/develop -- prisma/migrations
  echo "-- .env.example changes"
  git -C "$r" diff origin/main origin/develop -- .env.example | grep '^[+-][A-Za-z#]'
  echo "-- dependency changes (package.json)"
  git -C "$r" diff origin/main origin/develop -- package.json | grep -E '^[+-] +"[^"]+": "[~^0-9]'
  echo "-- on main but not in develop (anything listed must be merged back into develop)"
  git -C "$r" log --no-merges --pretty='%h %s' origin/develop..origin/main
done
exit 0
