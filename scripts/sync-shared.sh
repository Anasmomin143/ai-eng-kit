#!/usr/bin/env bash
# sync-shared.sh — copy each file in shared/ into the skills that use it (shared/MANIFEST).
#
# Usage: scripts/sync-shared.sh           copy (and make executable); prints what changed
#        scripts/sync-shared.sh --check   change nothing; exit 1 and list any copy that drifted
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$KIT_ROOT" || exit 1
check=0
[ "${1:-}" = "--check" ] && check=1

bad=0
while read -r file folder skills; do
  case "$file" in '' | '#'*) continue ;; esac
  src="shared/$file"
  [ -f "$src" ] || { echo "missing $src"; bad=1; continue; }
  for s in $skills; do
    [ -d "skills/$s" ] || { echo "MANIFEST names skills/$s, which does not exist"; bad=1; continue; }
    dst="skills/$s/$folder/$file"
    want_x=0; case "$file" in *.sh) want_x=1 ;; esac
    if cmp -s "$src" "$dst" && { [ "$want_x" = 0 ] || [ -x "$dst" ]; }; then continue; fi
    if [ "$check" = 1 ]; then
      echo "drifted $dst (edit $src, then run scripts/sync-shared.sh)"; bad=1
    else
      mkdir -p "skills/$s/$folder" && cp "$src" "$dst" && echo "copied $dst"
      [ "$want_x" = 0 ] || chmod +x "$dst"
    fi
  done
done < shared/MANIFEST
exit $bad
