#!/usr/bin/env bash
# init-project.sh — bootstrap a project to use the ai-eng kit.
# Copies the CLAUDE.md template and the docs/ scaffold into a target repo, then prints the
# settings snippet that auto-enables the plugin. Non-destructive: never overwrites existing files.
#
# Usage:
#   scripts/init-project.sh [TARGET_DIR]
#   (TARGET_DIR defaults to the current directory)

set -euo pipefail

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET="${1:-$(pwd)}"

if [ ! -d "$TARGET" ]; then
  echo "error: target directory does not exist: $TARGET" >&2
  exit 1
fi

echo "ai-eng kit → bootstrapping: $TARGET"
echo

# 1. CLAUDE.md (only if absent)
if [ -e "$TARGET/CLAUDE.md" ]; then
  echo "  skip  CLAUDE.md already exists (left untouched)"
else
  cp "$KIT_ROOT/templates/CLAUDE.md.template" "$TARGET/CLAUDE.md"
  echo "  add   CLAUDE.md   (from template — fill in the <PLACEHOLDERS>)"
fi

# 2. docs/ scaffold (copy files that don't already exist)
copied=0
while IFS= read -r -d '' src; do
  rel="${src#"$KIT_ROOT/templates/"}"          # e.g. docs/api/README.md
  dest="$TARGET/$rel"
  if [ -e "$dest" ]; then
    continue
  fi
  mkdir -p "$(dirname "$dest")"
  cp "$src" "$dest"
  copied=$((copied + 1))
done < <(find "$KIT_ROOT/templates/docs" -type f -print0)
echo "  add   docs/ scaffold   ($copied file(s) added; existing files preserved)"

echo
echo "Next steps:"
echo "  1. Fill in $TARGET/CLAUDE.md and the files under $TARGET/docs/ from your actual code."
echo "     (See the ai-engineering-kit repo's examples/hms/ for a worked instance.)"
echo "  2. Enable the plugin for this project by adding this to $TARGET/.claude/settings.json:"
cat <<'JSON'

  {
    "extraKnownMarketplaces": {
      "appzad-ai-eng": {
        "source": { "source": "github", "repo": "appzad-org/ai-engineering-kit" }
      }
    },
    "enabledPlugins": {
      "ai-eng@appzad-ai-eng": true
    }
  }

JSON
echo "  3. Or install interactively:"
echo "       /plugin marketplace add appzad-org/ai-engineering-kit"
echo "       /plugin install ai-eng@appzad-ai-eng"
echo
echo "Then use:  /ai-eng:feature <request> · /ai-eng:debug <problem> · /ai-eng:review · /ai-eng:status"
echo "           /ai-eng:ship <feature> · /ai-eng:announce · /ai-eng:docs-sync"
