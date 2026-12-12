#!/usr/bin/env bash
# validate.sh — check that the kit stays portable across coding agents.
#
# Every skill must be a plain Agent Skills folder (agentskills.io) with nothing that only
# one tool understands, and the per-tool manifests must agree with each other. CI runs this
# on every PR; run it locally before pushing.
#
# Usage: scripts/validate.sh
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$KIT_ROOT" || exit 1

fail=0
err() { echo "  FAIL  $*"; fail=$((fail + 1)); }
ok() { echo "  ok    $*"; }

# The six frontmatter fields the Agent Skills spec defines. Anything else is rejected by
# strict loaders (e.g. skill uploads), so it is rejected here too.
SPEC_KEYS="name description license compatibility metadata allowed-tools"
# Syntax only one tool expands: Claude Code substitutions, plugin-namespaced slash commands,
# and inline shell injection.
TOOL_ONLY='\$\{?CLAUDE_[A-Z_]+|\$ARGUMENTS|/ai-eng:|^[[:space:]]*!`'
# Product names that must not leak into the kit (AGENTS.md rule 8). The kit is product-neutral:
# what differs between projects is a Kit settings key or a project playbook, never a skill edit.
PRODUCT_WORDS='\bhms\b|appzad'
PRODUCT_OK='(no-exceptions)'

echo "Skills"
names=""
# skills/ is the kit; install/ holds the standalone installer skill people drop into their agent first.
for dir in skills/*/ install/*/; do
  [ -d "$dir" ] || continue
  name="$(basename "$dir")"
  file="${dir}SKILL.md"
  before=$fail
  names="$names $name"

  if [ ! -f "$file" ]; then err "$name: no SKILL.md"; continue; fi
  [ "$(sed -n 1p "$file")" = "---" ] || err "$name: SKILL.md must start with YAML frontmatter"
  fm="$(awk 'NR==1{next} /^---[[:space:]]*$/{exit} {print}' "$file")"

  for key in $(printf '%s\n' "$fm" | sed -n 's/^\([A-Za-z][A-Za-z0-9_-]*\):.*/\1/p'); do
    case " $SPEC_KEYS " in
      *" $key "*) ;;
      *) err "$name: frontmatter field '$key' is not in the Agent Skills spec" ;;
    esac
  done

  fm_name="$(printf '%s\n' "$fm" | sed -n 's/^name:[[:space:]]*//p')"
  [ "$fm_name" = "$name" ] || err "$name: frontmatter name '$fm_name' must match the folder name"
  printf '%s' "$name" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' ||
    err "$name: name must be lowercase letters, digits, and single hyphens"
  [ "${#name}" -le 64 ] || err "$name: name is longer than 64 characters"

  desc="$(printf '%s\n' "$fm" | sed -n 's/^description:[[:space:]]*//p')"
  [ -n "$desc" ] || err "$name: description is missing"
  [ "${#desc}" -le 1024 ] || err "$name: description is ${#desc} characters (max 1024)"
  compat="$(printf '%s\n' "$fm" | sed -n 's/^compatibility:[[:space:]]*//p')"
  [ "${#compat}" -le 500 ] || err "$name: compatibility is ${#compat} characters (max 500)"

  lines="$(wc -l < "$file" | tr -d ' ')"
  [ "$lines" -le 500 ] || err "$name: SKILL.md is $lines lines (keep it under 500; move detail to references/)"

  hits="$(grep -rnE "$TOOL_ONLY" "$dir" 2>/dev/null)"
  [ -z "$hits" ] || err "$name: tool-specific syntax (use plain words and relative paths):
$hits"
  hits="$(grep -rniE "$PRODUCT_WORDS" "$dir" 2>/dev/null | grep -vE "^[^:]*/$PRODUCT_OK:[0-9]+:")"
  [ -z "$hits" ] || err "$name: names a specific product (make it a Kit setting instead):
$hits"

  # Relative links must resolve inside the skill folder (skills are installed on their own).
  for link in $(grep -oE '\]\([^)#]+\)' "$file" | sed -e 's/^](//' -e 's/)$//'); do
    case "$link" in
      http://*|https://*|mailto:*) continue ;;
      /*|*..*) err "$name: link '$link' points outside the skill folder" ;;
      *) [ -e "$dir$link" ] || err "$name: link '$link' does not exist" ;;
    esac
  done

  for script in "$dir"scripts/*; do
    [ -f "$script" ] || continue
    [ -x "$script" ] || err "$name: $script is not executable"
  done

  grep -q "\`$name\`" README.md || err "$name: not listed in README.md"
  [ "$fail" -ne "$before" ] || ok "$name"
done
[ -n "$names" ] || err "no skills found under skills/"

echo "Shared files"
if out="$(bash scripts/sync-shared.sh --check)"; then ok "every copy matches shared/ (shared/MANIFEST)"
else err "shared copies drifted:
$out"; fi

echo "Manifests"
# First top-level "key": "value" in a JSON file (the manifests keep these on their own line).
field() { sed -n "s/^  \"$2\":[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$1" | head -n 1; }
manifests=".claude-plugin/plugin.json plugin.json gemini-extension.json"
ref_version="$(field .claude-plugin/plugin.json version)"
ref_name="$(field .claude-plugin/plugin.json name)"
for m in $manifests .claude-plugin/marketplace.json; do
  if [ ! -f "$m" ]; then err "$m is missing"; continue; fi
  if command -v python3 >/dev/null 2>&1; then
    python3 -m json.tool "$m" >/dev/null 2>&1 || err "$m is not valid JSON"
  fi
done
for m in $manifests; do
  [ -f "$m" ] || continue
  before=$fail
  [ "$(field "$m" name)" = "$ref_name" ] || err "$m: name '$(field "$m" name)' ≠ '$ref_name'"
  [ "$(field "$m" version)" = "$ref_version" ] ||
    err "$m: version '$(field "$m" version)' ≠ '$ref_version' (bump all three together)"
  [ "$fail" -ne "$before" ] || ok "$m  ($ref_name $ref_version)"
done
grep -q "\"name\": \"$ref_name\"" .claude-plugin/marketplace.json ||
  err ".claude-plugin/marketplace.json: no plugin entry named '$ref_name'"

echo "Templates"
TPL=skills/setup/assets
[ -f "$TPL/AGENTS.md.template" ] || err "$TPL/AGENTS.md.template is missing"
if grep -q '^```yaml kit-settings[[:space:]]*$' "$TPL/AGENTS.md.template" 2>/dev/null; then
  ok "$TPL/AGENTS.md.template has a Kit settings block"
else
  err "$TPL/AGENTS.md.template: no \`\`\`yaml kit-settings block"
fi
for shim in "$TPL/CLAUDE.md" "$TPL/GEMINI.md"; do
  if head -n 1 "$shim" 2>/dev/null | grep -Eq '^@(\./)?AGENTS\.md[[:space:]]*$'; then
    ok "$shim imports AGENTS.md"
  else
    err "$shim: first line must import AGENTS.md"
  fi
done

echo
if [ "$fail" -eq 0 ]; then echo "All checks passed."; exit 0; fi
echo "Validation failed: $fail problem(s)."
exit 1
