#!/usr/bin/env bash
# check.sh — read-only SEO check of a public website. Prints one line per check
# (PASS / FAIL / WARN / INFO) and exits 1 when anything FAILs.
#
# Usage: bash <skill dir>/scripts/check.sh [--root DIR] [base-url]
#   base-url  default: the seo.url Kit setting (production). A preview deploy or
#             http://localhost:3000 also works; redirect and HSTS checks run only for seo.url.
# Kit settings read (all optional except a URL):
#   seo.url             production base URL, e.g. https://www.example.com
#   seo.site-name       the brand name the home page's JSON-LD should carry
#   seo.noindex-paths   space-separated paths that must answer with noindex (private pages)
#   seo.title-max       longest acceptable <title>, default 65
# Needs only bash, curl and grep. (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

ROOT="$PWD"
if [ "${1:-}" = "--root" ]; then ROOT="$2"; shift 2; fi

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

PROD="$(setting seo.url)"; PROD="${PROD%/}"
BASE="${1:-$PROD}"; BASE="${BASE%/}"
[ -n "$BASE" ] || { echo "usage: check.sh [base-url]   (or set seo.url in the Kit settings)" >&2; exit 2; }
SITE_NAME="$(setting seo.site-name)"
NOINDEX_PATHS="$(setting seo.noindex-paths)"
TITLE_MAX="$(setting seo.title-max 65)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
fails=0

say() { printf '%-5s %-34s %s\n' "$1" "$2" "$3"; [ "$1" = FAIL ] && fails=$((fails + 1)); return 0; }
get() { curl -s -m 25 -A "kit-seo-check" -D "$TMP/h" -o "$TMP/b" -w '%{http_code}' "$1"; }
header() { grep -i "^$1:" "$TMP/h" | tail -1 | tr -d '\r' | cut -d' ' -f2-; }
count() { grep -o "$1" "$TMP/b" | wc -l | tr -d ' '; }

# --- robots.txt
code=$(get "$BASE/robots.txt")
if [ "$code" != 200 ]; then say FAIL robots.txt "returns $code"
else
  # Only the group that applies to every crawler (User-agent: *) can block the whole site; a
  # "Disallow: /" under a named bot only shuts out that bot.
  blocked="$(tr -d '\r' < "$TMP/b" | awk '
    /^[[:space:]]*#/ { next }
    tolower($1) == "user-agent:" { if (!ingrp) star = 0; ingrp = 1; if ($2 == "*") star = 1; next }
    { ingrp = 0 }
    star && tolower($1) == "disallow:" && $2 == "/" && NF == 2 { print "yes"; exit }')"
  [ "$blocked" = yes ] && say FAIL robots.txt "blocks the whole site (User-agent: * / Disallow: /)" || say PASS robots.txt "200, site not blocked"
  grep -qi "^Sitemap: *$BASE/" "$TMP/b" && say PASS "robots.txt sitemap line" "present" || say WARN "robots.txt sitemap line" "no Sitemap: line for $BASE"
fi

# --- sitemap.xml
code=$(get "$BASE/sitemap.xml")
if [ "$code" != 200 ]; then
  say FAIL sitemap.xml "returns $code"; : > "$TMP/pages"
else
  grep -o '<loc>[^<]*</loc>' "$TMP/b" | sed 's/<[^>]*>//g' > "$TMP/pages"
  say PASS sitemap.xml "200, $(wc -l < "$TMP/pages" | tr -d ' ') URLs"
fi
[ -s "$TMP/pages" ] || { say WARN "sitemap pages" "none listed; checking the home page only"; echo "$BASE/" > "$TMP/pages"; }

# --- every page: status, title, description, canonical, noindex
: > "$TMP/titles"; : > "$TMP/descs"
while IFS= read -r url; do
  [ -n "$url" ] || continue
  # A sitemap built for production lists production URLs: check the same path on BASE.
  [ -n "$PROD" ] && [ "$BASE" != "$PROD" ] && url="$BASE${url#"$PROD"}"
  path="${url#"$BASE"}"; path="${path:-/}"
  code=$(get "$url")
  [ "$code" = 200 ] || { say FAIL "page $path" "returns $code"; continue; }
  title=$(grep -o '<title[^>]*>[^<]*</title>' "$TMP/b" | head -1 | sed 's/<[^>]*>//g')
  desc=$(grep -o '<meta name="description" content="[^"]*"' "$TMP/b" | head -1 | sed 's/.*content="//; s/"$//')
  canon_n=$(count '<link rel="canonical"')
  canon=$(grep -o '<link rel="canonical" href="[^"]*"' "$TMP/b" | head -1 | sed 's/.*href="//; s/"$//')
  problems=""
  [ -n "$title" ] || problems="$problems no title;"
  [ "${#title}" -le "$TITLE_MAX" ] || problems="$problems title is ${#title} characters (over $TITLE_MAX);"
  [ -n "$desc" ] || problems="$problems no description;"
  [ "$canon_n" = 1 ] || problems="$problems $canon_n canonical tags (want 1);"
  if [ -n "$canon" ] && [ -n "$PROD" ]; then
    want="${url#"$BASE"}"; [ "${canon%/}" = "${PROD}${want%/}" ] || [ "${canon%/}" = "${url%/}" ] || problems="$problems canonical is '$canon';"
  fi
  grep -qi '<meta name="robots" content="[^"]*noindex' "$TMP/b" && problems="$problems noindex meta;"
  header x-robots-tag | grep -qi noindex && problems="$problems noindex header;"
  [ -z "$problems" ] && say PASS "page $path" "$title" || say FAIL "page $path" "$problems"
  echo "$title" >> "$TMP/titles"; echo "$desc" >> "$TMP/descs"
done < "$TMP/pages"
dup=$(sort "$TMP/titles" | uniq -d | head -1)
[ -z "$dup" ] && say PASS "unique titles" "$(wc -l < "$TMP/titles" | tr -d ' ') pages" || say FAIL "unique titles" "repeated: $dup"
dup=$(sort "$TMP/descs" | uniq -d | head -1)
[ -z "$dup" ] && say PASS "unique descriptions" "ok" || say FAIL "unique descriptions" "repeated: $dup"

# --- home page: structured data, viewport, favicon
code=$(get "$BASE/")
n=$(count '<script type="application/ld+json"')
if [ "$n" -ge 1 ]; then
  if [ -n "$SITE_NAME" ] && ! grep -q "\"name\": *\"$SITE_NAME\"" "$TMP/b"; then
    say WARN "home JSON-LD" "$n block(s), none named \"$SITE_NAME\""
  else
    say PASS "home JSON-LD" "$n block(s)"
  fi
else
  say WARN "home JSON-LD" "none (a WebSite or Organization block helps search engines show the site name)"
fi
grep -q '<meta name="viewport"' "$TMP/b" && say PASS viewport "present" || say FAIL viewport "missing on the home page"
icon=$(grep -o '<link rel="[^"]*icon[^"]*" href="[^"]*"' "$TMP/b" | head -1 | sed 's/.*href="//; s/"$//')
if [ -n "$icon" ]; then
  case "$icon" in http*) iurl="$icon" ;; /*) iurl="$BASE$icon" ;; *) iurl="$BASE/$icon" ;; esac
  code=$(get "$iurl"); [ "$code" = 200 ] && say PASS favicon "$icon" || say FAIL favicon "$icon returns $code"
else
  code=$(get "$BASE/favicon.ico"); [ "$code" = 200 ] && say PASS favicon "/favicon.ico" || say FAIL favicon "no icon link and no /favicon.ico"
fi

# --- pages that must stay out of search
code=$(get "$BASE/kit-seo-check-missing-page")
if [ "$code" = 404 ]; then say PASS "404 page" "unknown paths return 404"
else say FAIL "404 page" "an unknown path returns $code (want 404)"; fi
for p in $NOINDEX_PATHS; do
  get "$BASE$p" > /dev/null
  if header x-robots-tag | grep -qi noindex || grep -qi '<meta name="robots" content="[^"]*noindex' "$TMP/b"; then
    say PASS "noindex $p" "noindex"
  else
    say FAIL "noindex $p" "no noindex header or meta"
  fi
done

# --- production only: https redirect, HSTS
if [ -n "$PROD" ] && [ "$BASE" = "$PROD" ]; then
  http="http://${PROD#https://}/"
  to=$(curl -s -m 25 -o /dev/null -w '%{redirect_url}' "$http")
  case "$to" in https://*) say PASS "redirect $http" "$to" ;; *) say FAIL "redirect $http" "goes to '${to:-nowhere}'" ;; esac
  get "$BASE/" > /dev/null
  [ -n "$(header strict-transport-security)" ] && say PASS HSTS "$(header strict-transport-security)" || say WARN HSTS "no Strict-Transport-Security header"
fi

echo
[ "$fails" = 0 ] && echo "All checks passed." || echo "$fails check(s) failed."
[ "$fails" = 0 ]
