#!/usr/bin/env bash
# install-skills.sh — put the kit's skills where a coding agent looks for them.
#
# The folders under skills/ follow the Agent Skills standard (agentskills.io), so any
# agent that supports it can use them as they are. Tools with a plugin or extension
# system install this repo directly (see the README); this script covers the rest by
# copying the skill folders into a skills directory, or zipping them for upload.
#
# Usage:
#   scripts/install-skills.sh --project [DIR]   into DIR/.agents/skills (DIR defaults to .)
#   scripts/install-skills.sh --user            into ~/.agents/skills
#   scripts/install-skills.sh --dest DIR        into any skills directory (e.g. .claude/skills)
#   scripts/install-skills.sh --zip [DIR]       one <skill>.zip per skill in DIR (default ./dist)
#
# Options:
#   --only a,b   only the named skills
#   --link       symlink to this checkout instead of copying: edits and `git pull` here are
#                live in every agent at once, with nothing to sync
#   --force      replace a skill that already exists at the destination
#
# Non-destructive by default: an existing skill folder is skipped, not overwritten.
# (bash 3.2 compatible — runs on stock macOS.)
set -euo pipefail

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
SRC="$KIT_ROOT/skills"

usage() { sed -n '2,/^# (bash/p' "${BASH_SOURCE[0]}" | sed -e 's/^# \{0,1\}//' -e '$d'; }
die() { echo "error: $*" >&2; exit 1; }
# True when $1 is a value, not another flag (used for the optional DIR arguments).
is_value() { [ -n "${1:-}" ] && [ "${1#--}" = "$1" ]; }

mode="" dest="" only="" link=0 force=0
while [ $# -gt 0 ]; do
  case "$1" in
    --project)
      mode=copy; dir="."
      if is_value "${2:-}"; then dir="$2"; shift; fi
      [ -d "$dir" ] || die "project directory does not exist: $dir"
      dest="$dir/.agents/skills" ;;
    --user) mode=copy; dest="$HOME/.agents/skills" ;;
    --dest)
      is_value "${2:-}" || die "--dest needs a directory"
      mode=copy; dest="$2"; shift ;;
    --zip)
      mode=zip; dest="dist"
      if is_value "${2:-}"; then dest="$2"; shift; fi ;;
    --only)
      is_value "${2:-}" || die "--only needs a comma-separated list of skill names"
      only="$2"; shift ;;
    --link) link=1 ;;
    --force) force=1 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "unknown argument: $1" ;;
  esac
  shift
done
[ -n "$mode" ] || { usage >&2; die "choose one of --project, --user, --dest, --zip"; }
[ "$mode" = zip ] && [ "$link" = 1 ] && die "--link cannot be combined with --zip"

# The skills to install: every folder with a SKILL.md, or the --only subset.
skills=""
for d in "$SRC"/*/; do
  [ -f "${d}SKILL.md" ] && skills="$skills $(basename "$d")"
done
if [ -n "$only" ]; then
  picked=""
  for name in $(echo "$only" | tr ',' ' '); do
    case " $skills " in
      *" $name "*) picked="$picked $name" ;;
      *) die "no such skill: $name (available:$skills)" ;;
    esac
  done
  skills="$picked"
fi

mkdir -p "$dest"
dest="$(cd "$dest" && pwd -P)"
done_count=0 skipped=0

# Where a --link points. When this checkout sits inside the project it is linked into
# (<root>/ai-engineering-kit next to <root>/.agents/skills), link relatively so the root
# folder can be moved or mirrored; otherwise link to the absolute path.
link_base="$SRC"
case "$dest" in
  "$(dirname "$KIT_ROOT")"/*/skills)
    [ "$(dirname "$(dirname "$dest")")" = "$(dirname "$KIT_ROOT")" ] &&
      link_base="../../$(basename "$KIT_ROOT")/skills" ;;
esac

for name in $skills; do
  if [ "$mode" = zip ]; then
    command -v zip >/dev/null 2>&1 || die "zip is not installed"
    rm -f "$dest/$name.zip"
    # The archive holds the skill folder itself at its root, as skill uploads expect.
    (cd "$SRC" && zip -qr "$dest/$name.zip" "$name" -x '*.DS_Store')
    echo "  zip   $name.zip"
    done_count=$((done_count + 1))
    continue
  fi

  target="$dest/$name"
  if [ -e "$target" ] || [ -L "$target" ]; then
    if [ "$force" = 1 ]; then
      rm -rf "$target"
    else
      echo "  skip  $name (already there; --force replaces it)"
      skipped=$((skipped + 1))
      continue
    fi
  fi
  if [ "$link" = 1 ]; then
    ln -s "$link_base/$name" "$target"
    echo "  link  $name"
  else
    cp -R "$SRC/$name" "$target"
    echo "  add   $name"
  fi
  done_count=$((done_count + 1))
done

echo
if [ "$mode" = zip ]; then
  echo "$done_count archive(s) in $dest — upload them where your app adds custom skills."
else
  echo "$done_count skill(s) installed in $dest ($skipped skipped)."
  echo "Restart the agent (or reload its skills) so it picks them up."
fi
