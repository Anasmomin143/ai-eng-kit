#!/usr/bin/env bash
# check-guide.sh — keep an onboarding guide honest, for the kt skill.
#
# Three checks, read-only:
#   PATHS   every file or folder the guide cites (`backticked/paths` and relative [links](…))
#           must exist in the project. A guide that points at a file that moved is worse than none.
#   SECRETS nothing that looks like a secret value (KEY=value, private keys, common token shapes).
#           Guides name env keys only, never values.
#   FRESH   the guide's <!-- kt: … commits=repo@sha,… --> marker, and how many commits each repo
#           has moved since, so a re-run knows which areas to re-read.
#
# Usage: bash <kt skill dir>/scripts/check-guide.sh <guide.md> [PROJECT_ROOT]
#   (PROJECT_ROOT defaults to the current directory)
# Exit: 0 all clear · 1 a missing path or a possible secret · 2 usage error
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail
export GIT_OPTIONAL_LOCKS=0

GUIDE="${1:-}"
[ -n "$GUIDE" ] && [ -f "$GUIDE" ] || { echo "usage: check-guide.sh <guide.md> [PROJECT_ROOT]" >&2; exit 2; }
ROOT="$(cd "${2:-$PWD}" 2>/dev/null && pwd)" || { echo "error: no such directory: ${2:-}" >&2; exit 2; }
GDIR="$(cd "$(dirname "$GUIDE")" && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
rc=0

# ------------------------------------------------------------------ PATHS
# Candidates: `code spans` that look like a path (a slash or a file extension, no spaces, no
# placeholders or globs), and relative markdown link targets. Fenced blocks are skipped: they hold
# commands and diagrams, not citations.
awk '/^[[:space:]]*```/ { fence = !fence; next } !fence' "$GUIDE" > "$TMP/body"

grep -oE '`[^`]+`' "$TMP/body" | sed 's/^`//; s/`$//' | while IFS= read -r t; do
  case "$t" in
    *' '*|*'<'*|*'>'*|*'*'*|*'{'*|*'}'*|*'$'*|*'|'*|*'='*) continue ;;  # commands, placeholders, globs
    /*|~*|@*|http*|*://*|-*|.|..) continue ;;                           # routes, home, scopes, URLs, flags
  esac
  t="${t%%#*}"; t="${t%%:[0-9]*}"                                       # anchors, :line suffixes
  # A path has a slash, or ends in a file extension, or is a dotfile. `req.org.id` and
  # `OrdersService.list` are code symbols, not files: only real file extensions count.
  case "$t" in
    */*|.[A-Za-z]*) ;;
    *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs|*.json|*.jsonc|*.md|*.mdx|*.yml|*.yaml|*.toml|*.ini|*.cfg|*.conf) ;;
    *.py|*.rb|*.go|*.rs|*.java|*.kt|*.kts|*.swift|*.php|*.cs|*.c|*.h|*.cpp|*.hpp|*.ex|*.exs|*.dart) ;;
    *.sql|*.prisma|*.graphql|*.gql|*.proto|*.sh|*.css|*.scss|*.sass|*.less|*.html|*.vue|*.svelte|*.astro) ;;
    *.txt|*.lock|*.xml|*.gradle|*.tf|*.example|*.sample|*.env|Dockerfile|Makefile|Procfile|*.dockerfile) ;;
    *) continue ;;
  esac
  [ -n "$t" ] && printf 'code\t%s\n' "$t"
done > "$TMP/cands"

grep -oE '\]\([^)[:space:]]+\)' "$TMP/body" | sed 's/^](//; s/)$//' | while IFS= read -r t; do
  case "$t" in http*|*://*|mailto:*|\#*) continue ;; esac
  t="${t%%#*}"
  [ -n "$t" ] && printf 'link\t%s\n' "$t"
done >> "$TMP/cands"

sort -u "$TMP/cands" > "$TMP/uniq"
total=0; missing=0
while IFS="$(printf '\t')" read -r kind t; do
  total=$((total + 1))
  if [ "$kind" = link ]; then
    # Links resolve from the guide's own folder, as a markdown viewer would.
    [ -e "$GDIR/$t" ] && continue
  else
    # Code spans are written from the project root (or from inside one repo of a multi-repo root).
    [ -e "$ROOT/$t" ] && continue
    found=""
    for d in "$ROOT"/*/; do [ -e "$d$t" ] && { found=1; break; }; done
    [ -n "$found" ] && continue
    # A git-ignored path (`.env`, `dist/`) is one the reader creates locally: fine to cite.
    for d in "$ROOT" "$ROOT"/*/; do
      git -C "$d" check-ignore -q "$t" 2>/dev/null && { found=1; break; }
    done
    [ -n "$found" ] && continue
  fi
  missing=$((missing + 1))
  [ "$missing" -eq 1 ] && echo "PATHS   missing (fix the path, or drop the citation if it is not a path):"
  printf '  %-5s %s\n' "$kind" "$t"
done < "$TMP/uniq"
if [ "$missing" -eq 0 ]; then echo "PATHS   ok — $total cited paths all exist"; else rc=1; fi

# ------------------------------------------------------------------ SECRETS
# Values only: a key name on its own is fine and expected.
grep -nE '(^|[^A-Za-z])[A-Z0-9_]*(SECRET|TOKEN|PASSWORD|PASSWD|API_?KEY|PRIVATE_?KEY|ACCESS_?KEY|DSN|DATABASE_URL)[A-Z0-9_]*[[:space:]]*[=:][[:space:]]*["'"'"']?[^[:space:]"'"'"'<…]{6,}' "$GUIDE" \
  | grep -vE '[=:][[:space:]]*["'"'"']?(<|\.\.\.|…|xxx|changeme|your[-_]|example|placeholder|\$\{?[A-Z])' > "$TMP/sec1" || true
grep -nE -- '-----BEGIN [A-Z ]*PRIVATE KEY-----|AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|sk-[A-Za-z0-9_-]{20,}|xox[abprs]-[A-Za-z0-9-]{10,}|AIza[0-9A-Za-z_-]{35}|eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}\.' "$GUIDE" > "$TMP/sec2" || true
if [ -s "$TMP/sec1" ] || [ -s "$TMP/sec2" ]; then
  echo "SECRETS possible secret values — replace each with the key name only (line numbers shown, values hidden):"
  cat "$TMP/sec1" "$TMP/sec2" | cut -d: -f1 | sort -un | sed 's/^/  line /'
  rc=1
else
  echo "SECRETS ok — no secret-looking values"
fi

# ------------------------------------------------------------------ FRESH
marker="$(grep -oE '<!-- kt:[^>]*-->' "$GUIDE" | tail -1)"
if [ -z "$marker" ]; then
  echo "FRESH   no <!-- kt: … --> marker yet (add one when the guide is written)"
else
  echo "FRESH   $(printf '%s' "$marker" | sed 's/<!-- kt:[[:space:]]*//; s/[[:space:]]*-->//')"
  commits="$(printf '%s' "$marker" | sed -n 's/.*commits=\([^;[:space:]]*\).*/\1/p')"
  printf '%s\n' "$commits" | tr ',' '\n' | while IFS= read -r pair; do
    [ -n "$pair" ] || continue
    repo="${pair%@*}"; sha="${pair##*@}"
    if [ "$repo" = "." ]; then dir="$ROOT"; else dir="$ROOT/$repo"; fi
    if ! git -C "$dir" rev-parse --git-dir >/dev/null 2>&1; then
      printf '  %-14s not a git repo here\n' "$repo"; continue
    fi
    if ! git -C "$dir" cat-file -e "$sha^{commit}" 2>/dev/null; then
      printf '  %-14s %s not found (history rewritten, or not fetched) — re-read everything\n' "$repo" "$sha"; continue
    fi
    n="$(git -C "$dir" rev-list --count "$sha..HEAD" 2>/dev/null || echo '?')"
    if [ "$n" = 0 ]; then
      printf '  %-14s up to date with %s\n' "$repo" "$sha"
    else
      printf '  %-14s %s commits since %s; most-changed folders:\n' "$repo" "$n" "$sha"
      git -C "$dir" diff --name-only "$sha" HEAD 2>/dev/null | awk -F/ '{ print (NF > 2 ? $1 "/" $2 : (NF > 1 ? $1 : "(root)")) }' \
        | sort | uniq -c | sort -rn | head -8 | sed 's/^ */    /'
    fi
  done
fi

exit "$rc"
