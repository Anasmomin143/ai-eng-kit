#!/usr/bin/env bash
# Read-only drift report for the HMS docs. Changes nothing.
#   1. PRs merged since docs/progress/state.md was last verified
#   2. backend routes vs the backend/README.md endpoint table
#   3. backend modules that no docs/features/*.md mentions
#   4. the kit's examples/hms copy vs the live HMS root
#
# Usage: bash .claude/skills/hms-docs-sync/docs-check.sh
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# --- 1. merged PRs since the last verify ------------------------------------
since="$(grep -oE 'Last verified against code: [0-9]{4}-[0-9]{2}-[0-9]{2}' "$ROOT/docs/progress/state.md" | grep -oE '[0-9-]{10}')"
echo "== 1. PRs merged since state.md was last verified (${since:-unknown}) =="
if [ -z "$since" ]; then
  echo "   (no 'Last verified against code: YYYY-MM-DD' line found)"
else
  for repo in backend webapp; do
    remote="$(git -C "$ROOT/$repo" remote get-url origin 2>/dev/null | sed -E 's#.*github.com[:/]##; s#\.git$##')"
    [ -n "$remote" ] || continue
    if out="$(gh pr list --repo "$remote" --state merged --search "merged:>=$since" \
        --json number,title,mergedAt --jq '.[] | "   \(.mergedAt[0:10])  #\(.number)  \(.title)"' 2>&1)"; then
      echo "-- $repo"; [ -n "$out" ] && echo "$out" || echo "   (none)"
    else
      echo "-- $repo: gh failed: ${out%%$'\n'*}"
    fi
  done
fi

# --- 2. routes in code vs README table ---------------------------------------
echo
echo "== 2. backend routes vs README endpoint table =="
find "$ROOT/backend/src" -name '*.controller.ts' -print0 | xargs -0 awk -v q="'" '
  /@Controller\(/ {
    p = $0; sub(/.*@Controller\(/, "", p); sub(/\).*/, "", p); gsub(q, "", p); gsub(/"/, "", p); prefix = p
  }
  /@(Get|Post|Patch|Put|Delete)\(/ {
    m = $0; match(m, /@(Get|Post|Patch|Put|Delete)/)
    meth = toupper(substr(m, RSTART + 1, RLENGTH - 1))
    a = m; sub(/.*@(Get|Post|Patch|Put|Delete)\(/, "", a); sub(/\).*/, "", a); gsub(q, "", a); gsub(/"/, "", a)
    path = "/api/v1"; if (prefix != "") path = path "/" prefix; if (a != "") path = path "/" a
    print meth, path
  }' | sort -u >"$TMP/code"
grep -oE '^\| (GET|POST|PATCH|PUT|DELETE) \| `/api/v1[^`?]*' "$ROOT/backend/README.md" \
  | sed -E 's/^\| ([A-Z]+) \| `/\1 /' | sort -u >"$TMP/readme"
missing="$(comm -23 "$TMP/code" "$TMP/readme")"
stale="$(comm -13 "$TMP/code" "$TMP/readme")"
echo "   $(wc -l <"$TMP/code" | tr -d ' ') routes in code, $(wc -l <"$TMP/readme" | tr -d ' ') in README"
[ -n "$missing" ] && echo "   in code, not in README:" && echo "$missing" | sed 's/^/     /'
[ -n "$stale" ] && echo "   in README, not in code:" && echo "$stale" | sed 's/^/     /'
[ -z "$missing$stale" ] && echo "   in sync"

# --- 3. modules without a feature doc -----------------------------------------
echo
echo "== 3. backend modules no feature doc mentions =="
none=1
for dir in "$ROOT"/backend/src/*/; do
  mod="$(basename "$dir")"
  ls "$dir"*.controller.ts >/dev/null 2>&1 || continue
  if ! grep -qil "$mod" "$ROOT"/docs/features/*.md 2>/dev/null; then
    echo "   $mod"; none=0
  fi
done
[ "$none" -eq 1 ] && echo "   (all covered)"

# --- 4. kit example drift -------------------------------------------------------
echo
echo "== 4. kit examples/hms vs HMS root =="
KIT="$ROOT/ai-engineering-kit/examples/hms"
if [ -d "$KIT" ]; then
  d="$( { for f in AGENTS.md CLAUDE.md GEMINI.md; do diff -q "$ROOT/$f" "$KIT/$f"; done; \
          diff -rq "$ROOT/docs" "$KIT/docs"; \
          diff -rq "$ROOT/.claude/skills" "$KIT/.claude/skills"; } 2>&1 )"
  [ -z "$d" ] && echo "   in sync" || echo "$d" | sed 's/^/   /'
else
  echo "   (no kit example found)"
fi
