#!/usr/bin/env bash
# worktree.sh — give one sub-issue its own checkout of every project repo, so several workers can
# build in parallel without switching each other's branches.
#
#   bash <skill dir>/scripts/worktree.sh [--root DIR] add <issue> <slug>   # <worktrees.dir>/<issue>/<repo>
#   bash <skill dir>/scripts/worktree.sh [--root DIR] remove <issue>       # refuses while a checkout has uncommitted work
#
# Repos: the `repos` Kit setting, else the root if it is a repo, else every direct subfolder that is.
# Each branch (<branch-prefix><slug>) is cut from a fresh origin/<base-branch> with --no-track, so a
# later `git push -u origin HEAD:refs/heads/<branch>` can never land on the base branch. Local .env
# files are copied in (gitignored, never printed). Dependencies are not installed here.
# (bash 3.2 compatible — runs on stock macOS.)
set -euo pipefail

ROOT="$PWD"
if [ "${1:-}" = "--root" ]; then ROOT="$2"; shift 2; fi
ROOT="$(cd "$ROOT" && pwd)"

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

cmd="${1:-}"; n="${2:-}"
[ -n "$n" ] || { echo "usage: worktree.sh [--root DIR] add <issue> <slug> | remove <issue>" >&2; exit 2; }
WT="$ROOT/$(setting worktrees.dir .worktrees)/$n"
PREFIX="$(setting branch-prefix feature/)"

REPOS="$(setting repos)"
if [ -z "$REPOS" ]; then
  if [ -e "$ROOT/.git" ]; then REPOS="."
  else for d in "$ROOT"/*/; do [ -e "$d.git" ] && REPOS="$REPOS $(basename "$d")"; done; fi
fi
[ -n "$REPOS" ] || { echo "error: no git repos found under $ROOT" >&2; exit 1; }

base_of() {
  local r="$1" b
  b="$(setting "base-branch.$r" "$(setting base-branch)")"
  [ -n "$b" ] || b="$(git -C "$ROOT/$r" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##')"
  printf '%s' "${b:-main}"
}

case "$cmd" in
  add)
    slug="${3:?usage: worktree.sh add <issue> <slug>}"
    for r in $REPOS; do
      dest="$WT/$r"; [ "$r" = "." ] && dest="$WT/repo"
      if [ -d "$dest" ]; then echo "ok    $r already at ${dest#"$ROOT"/}"; continue; fi
      base="$(base_of "$r")"
      git -C "$ROOT/$r" fetch -q origin "$base"
      git -C "$ROOT/$r" worktree add -q --no-track -b "$PREFIX$slug" "$dest" "origin/$base"
      for e in "$ROOT/$r"/.env "$ROOT/$r"/.env.local; do [ -f "$e" ] && cp "$e" "$dest/"; done
      echo "ok    $r -> ${dest#"$ROOT"/} on $PREFIX$slug (from origin/$base)"
    done ;;
  remove)
    kept=""
    for r in $REPOS; do
      dest="$WT/$r"; [ "$r" = "." ] && dest="$WT/repo"
      [ -d "$dest" ] || continue
      if git -C "$ROOT/$r" worktree remove "$dest"; then echo "ok    removed ${dest#"$ROOT"/}"
      else kept="$kept $r"; fi
    done
    rmdir "$WT" 2>/dev/null || true
    [ -z "$kept" ] || { echo "KEPT  ${WT#"$ROOT"/}:$kept (uncommitted work; commit or ask the user)"; exit 1; } ;;
  *) echo "usage: worktree.sh [--root DIR] add <issue> <slug> | remove <issue>" >&2; exit 2 ;;
esac
