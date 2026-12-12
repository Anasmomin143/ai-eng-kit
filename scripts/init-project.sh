#!/usr/bin/env bash
# init-project.sh — copy the blank ai-eng kit scaffold into a project (the manual route).
#
# Adds AGENTS.md (the one entry file every agent reads, with an empty Kit settings block), the
# CLAUDE.md / GEMINI.md shims that import it, and the docs/ scaffold. Non-destructive: never
# overwrites an existing file. The guided route is the `setup` skill: ask your agent to "set up the
# kit" and it scans the project, asks questions, and writes these files filled in.
#
# Usage:
#   scripts/init-project.sh [--adopt] [--skills] [TARGET_DIR]
#   (TARGET_DIR defaults to the current directory)
#
# Options:
#   --adopt    open an existing Claude-only project to every agent: move its CLAUDE.md to
#              AGENTS.md (leaving a one-line CLAUDE.md that imports it) and link the project's
#              own skills between .claude/skills and .agents/skills, so each agent sees the
#              same instructions and the same skills. Skips the docs/ scaffold. Safe to
#              re-run after adding a project skill.
#   --skills   also copy the kit's skills into TARGET_DIR/.agents/skills (for agents without a
#              plugin/extension install; see scripts/install-skills.sh)
# (bash 3.2 compatible — runs on stock macOS.)

set -euo pipefail

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TPL="$KIT_ROOT/skills/setup/assets"   # the setup skill carries the templates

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

# 3. docs/ scaffold (copy files that don't already exist) — an adopted project has its own docs
if [ "$adopt" = 1 ]; then
  echo "  skip  docs/ scaffold   (--adopt leaves the project's docs as they are)"
else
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
fi

# 4. The project's own skills, visible to every agent (--adopt). Claude Code reads
#    .claude/skills; Codex, Gemini CLI, Antigravity and others read .agents/skills. Each real
#    skill folder in one gets a relative link in the other; nothing existing is replaced.
link_skills() {   # link_skills <from dir> <to dir>, both relative to TARGET
  local from="$1" to="$2" dir name linked=0
  for dir in "$TARGET/$from"/*/; do
    [ -f "${dir}SKILL.md" ] || continue
    dir="${dir%/}"
    [ -L "$dir" ] && continue                 # already a link; its real folder is the source
    name="$(basename "$dir")"
    if [ -e "$TARGET/$to/$name" ] || [ -L "$TARGET/$to/$name" ]; then continue; fi
    mkdir -p "$TARGET/$to"
    ln -s "../../$from/$name" "$TARGET/$to/$name"
    linked=$((linked + 1))
  done
  [ "$linked" -eq 0 ] || echo "  link  $linked project skill(s)   $from → $to"
}
if [ "$adopt" = 1 ]; then
  link_skills .claude/skills .agents/skills
  link_skills .agents/skills .claude/skills
fi

# 5. The kit's skills, vendored into the project (optional)
if [ "$skills" = 1 ]; then
  echo
  bash "$KIT_ROOT/scripts/install-skills.sh" --project "$TARGET"
fi

cat <<EOF

Next steps:
  1. Give your agent the skills — pick the line for the tool you use:
       Claude Code      /plugin marketplace add Anasmomin143/ai-eng-kit
                        /plugin install ai-eng@ai-eng-kit
       Gemini CLI       gemini extensions install https://github.com/Anasmomin143/ai-eng-kit
       Codex and other  $KIT_ROOT/scripts/install-skills.sh --project $TARGET
       agents           (or --user for every project; --zip for chat apps that take skill uploads)
  2. Open $TARGET in the agent and say "set up the kit": the setup skill grills you, then fills in
     AGENTS.md, its Kit settings, docs/ and a playbook per skill (docs/kit/) from your code and your
     answers — or, in an empty folder, helps you pick a stack and scaffolds it first. (Or fill them
     in by hand; the kit's skills/setup/references/settings.md documents every setting.)
  3. Ask for work in plain words — "add a filter to the orders list", "why does this return 500",
     "review my changes", "ship it", "where does the project stand" — or invoke a skill by name:
     feature · debug · review · ship · announce · status · sync · dev · ticket · epic ·
     epic-resolve · triage · grill · kt · release · docs-sync · screenshot · seed · modernize · seo
EOF
