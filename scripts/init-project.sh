#!/usr/bin/env bash
# init-project.sh — bootstrap a project to use the ai-eng kit with any coding agent.
#
# Adds AGENTS.md (the one entry file every agent reads), the CLAUDE.md / GEMINI.md shims that
# import it, and the docs/ scaffold. Non-destructive: never overwrites an existing file.
#
# Usage:
#   scripts/init-project.sh [--adopt] [--skills] [TARGET_DIR]
#   (TARGET_DIR defaults to the current directory)
#
# Options:
#   --adopt    the project already keeps its instructions in CLAUDE.md: move that file to
#              AGENTS.md and leave a one-line CLAUDE.md that imports it, so other agents read
#              the same instructions
#   --skills   also copy the kit's skills into TARGET_DIR/.agents/skills (for agents without a
#              plugin/extension install; see scripts/install-skills.sh)
# (bash 3.2 compatible — runs on stock macOS.)

set -euo pipefail

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TPL="$KIT_ROOT/templates"

adopt=0 skills=0 TARGET=""
while [ $# -gt 0 ]; do
  case "$1" in
    --adopt) adopt=1 ;;
    --skills) skills=1 ;;
    -h|--help) sed -n '2,/^# (bash/p' "${BASH_SOURCE[0]}" | sed -e 's/^# \{0,1\}//' -e '$d'; exit 0 ;;
    --*) echo "error: unknown option: $1" >&2; exit 1 ;;
    *) [ -z "$TARGET" ] || { echo "error: more than one target directory given" >&2; exit 1; }
       TARGET="$1" ;;
  esac
  shift
done
TARGET="${TARGET:-$(pwd)}"

if [ ! -d "$TARGET" ]; then
  echo "error: target directory does not exist: $TARGET" >&2
  exit 1
fi

# A shim is a CLAUDE.md / GEMINI.md whose first line imports AGENTS.md.
is_shim() { head -n 1 "$1" | grep -Eq '^@(\./)?AGENTS\.md[[:space:]]*$'; }

echo "ai-eng kit → bootstrapping: $TARGET"
echo

# 1. AGENTS.md — the entry file (only if absent)
if [ -e "$TARGET/AGENTS.md" ]; then
  echo "  skip  AGENTS.md already exists (left untouched)"
elif [ -e "$TARGET/CLAUDE.md" ] && ! is_shim "$TARGET/CLAUDE.md"; then
  if [ "$adopt" = 1 ]; then
    mv "$TARGET/CLAUDE.md" "$TARGET/AGENTS.md"
    echo "  move  CLAUDE.md → AGENTS.md   (check its heading and any mentions of CLAUDE.md inside)"
  else
    echo "  skip  AGENTS.md — this project keeps its instructions in CLAUDE.md."
    echo "        Re-run with --adopt to move them to AGENTS.md so every agent reads them."
  fi
else
  cp "$TPL/AGENTS.md.template" "$TARGET/AGENTS.md"
  echo "  add   AGENTS.md   (from template — fill in the <PLACEHOLDERS>)"
fi

# 2. Shims for tools that look for their own filename (only once AGENTS.md exists)
for shim in CLAUDE.md GEMINI.md; do
  if [ -e "$TARGET/$shim" ]; then
    echo "  skip  $shim already exists (left untouched)"
  elif [ -e "$TARGET/AGENTS.md" ]; then
    cp "$TPL/$shim" "$TARGET/$shim"
    echo "  add   $shim   (one line: imports AGENTS.md)"
  fi
done

# 3. docs/ scaffold (copy files that don't already exist)
copied=0
while IFS= read -r -d '' src; do
  rel="${src#"$TPL/"}"          # e.g. docs/api/README.md
  dest="$TARGET/$rel"
  if [ -e "$dest" ]; then
    continue
  fi
  mkdir -p "$(dirname "$dest")"
  cp "$src" "$dest"
  copied=$((copied + 1))
done < <(find "$TPL/docs" -type f -print0)
echo "  add   docs/ scaffold   ($copied file(s) added; existing files preserved)"

# 4. Skills, vendored into the project (optional)
if [ "$skills" = 1 ]; then
  echo
  bash "$KIT_ROOT/scripts/install-skills.sh" --project "$TARGET"
fi

cat <<EOF

Next steps:
  1. Fill in $TARGET/AGENTS.md and the files under $TARGET/docs/ from your actual code.
     (See the ai-engineering-kit repo's examples/hms/ for a worked instance.)
  2. Give your agent the skills — pick the line for the tool you use:
       Claude Code      /plugin marketplace add appzad-org/ai-engineering-kit
                        /plugin install ai-eng@appzad-ai-eng
       Gemini CLI       gemini extensions install https://github.com/appzad-org/ai-engineering-kit
       Codex and other  $KIT_ROOT/scripts/install-skills.sh --project $TARGET
       agents           (or --user for every project; --zip for chat apps that take skill uploads)
  3. Ask for work in plain words — "add a fee filter to the doctor list", "why does this return 500",
     "review my changes", "where does the project stand" — or invoke a skill by name:
     feature · debug · review · status · ship · announce · docs-sync
EOF
