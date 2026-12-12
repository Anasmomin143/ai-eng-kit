#!/usr/bin/env bash
# Bring a local checkout of the ai-engineering-kit up to date with its remote, report what
# changed, and re-link skills wherever this checkout is already linked.
#
# Never touches a checkout with uncommitted work and never switches branches: those are
# reported (DIRTY / ON BRANCH) so the caller can ask what to do.
#
# Usage: bash <kit-update skill dir>/scripts/update-kit.sh [KIT_DIR]
#   KIT_DIR defaults to the checkout this script lives in; failing that, a kit checkout
#   inside the current directory (e.g. ./ai-engineering-kit in a multi-repo root).
# Exit: 0 reported state (updated, up to date, DIRTY, ON BRANCH) · 1 git failed · 2 no checkout
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

# Everything runs inside main() so bash has parsed the whole file before the pull can
# replace this script on disk.
main() {
  # A kit checkout: holds this skill and is the top of its own git work tree.
  is_kit() {
    [ -f "$1/skills/kit-update/SKILL.md" ] || return 1
    [ "$(git -C "$1" rev-parse --show-toplevel 2>/dev/null)" = "$(cd "$1" && pwd -P)" ]
  }

  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
  SELF_ROOT="$(cd "$HERE/../../.." 2>/dev/null && pwd -P)"

  KIT=""
  if [ -n "${1:-}" ]; then
    is_kit "$1" || { echo "error: not a git checkout of the kit: $1" >&2; return 2; }
    KIT="$(cd "$1" && pwd -P)"
  elif is_kit "$SELF_ROOT"; then
    KIT="$SELF_ROOT"
  else
    for d in "$PWD/ai-engineering-kit" "$PWD"/*/; do
      d="${d%/}"
      if is_kit "$d"; then KIT="$(cd "$d" && pwd -P)"; break; fi
    done
  fi

  if [ -z "$KIT" ]; then
    echo "RESULT   NO CHECKOUT"
    echo "DETAIL   this skill is running from an installed copy ($SELF_ROOT), and no git"
    echo "         checkout of the kit was found in $PWD. Update the copy with the tool that"
    echo "         installed it, or pass the checkout's path."
    return 2
  fi

  g() { git -C "$KIT" "$@"; }
  version() { sed -n 's/^  "version":[[:space:]]*"\([^"]*\)".*/\1/p' "$KIT/.claude-plugin/plugin.json" | head -n 1; }

  echo "KIT      $KIT"
  [ "$SELF_ROOT" = "$KIT" ] ||
    echo "NOTE     this skill is running from a copy at $SELF_ROOT, not from the checkout"

  if ! g fetch --prune --quiet origin 2>/dev/null; then
    echo "RESULT   FAILED"
    echo "DETAIL   could not fetch from origin (offline, or no access to the remote)"
    return 1
  fi

  # Default branch from the remote (main, master, develop…), not assumed.
  default="$(g symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)"
  default="${default#origin/}"
  [ -n "$default" ] || default="main"
  branch="$(g rev-parse --abbrev-ref HEAD)"
  changes="$(g status --porcelain | wc -l | tr -d ' ')"
  old_sha="$(g rev-parse HEAD)"
  old_ver="$(version)"
  behind="$(g rev-list --count "HEAD..origin/$default" 2>/dev/null || echo '?')"

  if [ "$changes" -gt 0 ]; then
    echo "RESULT   DIRTY"
    echo "DETAIL   on $branch with $changes uncommitted change(s); $behind commit(s) behind origin/$default. Nothing pulled."
  elif [ "$branch" != "$default" ]; then
    echo "RESULT   ON BRANCH"
    echo "DETAIL   on $branch, not $default; $behind commit(s) behind origin/$default. Nothing pulled."
  elif ! g merge-base --is-ancestor HEAD "origin/$default" 2>/dev/null &&
       ! g merge-base --is-ancestor "origin/$default" HEAD 2>/dev/null; then
    # Diverged: the remote's history was rewritten, or there are local commits. `git cherry` marks
    # with "+" each local commit whose change is not upstream under any hash.
    unique="$(g cherry "origin/$default" HEAD 2>/dev/null | grep -c '^+' || true)"
    echo "RESULT   DIVERGED"
    if [ "$unique" = 0 ]; then
      echo "DETAIL   the remote history was rewritten; every local change is already upstream. Nothing pulled."
    else
      echo "DETAIL   $unique local commit(s) are not upstream. Nothing pulled."
      g cherry -v "origin/$default" HEAD | grep '^+' | head -n 10 | sed 's/^/  /'
    fi
    return 0
  elif [ "$behind" = "0" ]; then
    echo "RESULT   up to date"
    echo "DETAIL   on $default at $(g rev-parse --short HEAD)"
  elif err="$(g pull --ff-only --quiet 2>&1)"; then
    echo "RESULT   updated"
    echo "DETAIL   on $default, $(g rev-parse --short "$old_sha") -> $(g rev-parse --short HEAD)"
  else
    echo "RESULT   FAILED"
    echo "DETAIL   pull: ${err%%$'\n'*}"
    return 1
  fi

  new_ver="$(version)"
  if [ "$old_ver" = "$new_ver" ]; then echo "VERSION  $new_ver"; else echo "VERSION  $old_ver -> $new_ver"; fi

  if [ "$(g rev-parse HEAD)" != "$old_sha" ]; then
    echo
    echo "--- commits pulled ---"
    g log --oneline "$old_sha..HEAD" | head -n 15
    echo "--- skills changed ---"
    # A added · M modified · D removed, one line per skill folder.
    g diff --name-status "$old_sha" HEAD -- skills | awk '{
        n = split($NF, p, "/"); s = p[2]
        if (!(s in seen)) { seen[s] = $1; order[++c] = s } else if (seen[s] != $1) seen[s] = "M"
      } END { for (i = 1; i <= c; i++) print "  " seen[order[i]] "  " order[i]; if (!c) print "  (none)" }'
  fi

  # Re-link where this checkout is already linked: add skills that are new upstream and drop
  # links to ones that were removed. A skills directory with no link into this checkout is
  # left alone (it never opted in), and real folders are never replaced.
  root="$(dirname "$KIT")"
  for dir in "$root/.agents/skills" "$root/.claude/skills" "$HOME/.agents/skills"; do
    [ -d "$dir" ] || continue
    linked=0
    for entry in "$dir"/*; do
      [ -L "$entry" ] || continue
      target="$(cd "$dir" && cd "$(dirname "$(readlink "$entry")")" 2>/dev/null && pwd -P)"
      [ "$target" = "$KIT/skills" ] || continue
      linked=1
      [ -e "$entry" ] || { rm -f "$entry"; echo "unlink   $entry (skill removed upstream)"; }
    done
    [ "$linked" = 1 ] || continue
    echo
    echo "--- links in $dir ---"
    bash "$KIT/scripts/install-skills.sh" --dest "$dir" --link | grep -E '^  link ' || echo "  (all linked)"
  done
  return 0
}

main "$@"; exit $?
