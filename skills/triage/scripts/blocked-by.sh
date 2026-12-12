#!/usr/bin/env bash
# blocked-by.sh — add GitHub "blocked by" links to an issue: <issue> waits for each <blocker>.
#
# Usage: bash <skill dir>/scripts/blocked-by.sh <owner/repo> <issue> <blocker> [<blocker> ...]
#   Issue numbers, with or without "#". A link that already exists is left alone, and a closed
#   blocker is skipped (it no longer blocks anything). Never removes a link. Ends by printing the
#   links GitHub now holds for <issue>.
# Needs the gh CLI, signed in. Exit: 0 done · 1 something failed · 2 usage
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

if [ $# -lt 3 ] || [ "${1#*/}" = "$1" ]; then
  echo 'usage: blocked-by.sh <owner/repo> <issue> <blocker> [<blocker> ...]' >&2
  exit 2
fi
REPO="$1"; n="${2#\#}"; shift 2
api="repos/$REPO/issues"

have="$(gh api "$api/$n/dependencies/blocked_by" --paginate --jq '.[].number')" ||
  { echo "FAILED reading the links of #$n" >&2; exit 1; }
have=" $(printf '%s' "$have" | tr -d '\r' | tr '\n' ' ') "

rc=0
for b in "$@"; do
  b="${b#\#}"
  case "$b" in
    '' | *[!0-9]*) echo "error: '$b' is not an issue number" >&2; rc=1; continue ;;
  esac
  if [ "$b" = "$n" ]; then echo "error: #$n cannot block itself" >&2; rc=1; continue; fi
  case "$have" in *" $b "*) continue ;; esac
  info="$(gh api "$api/$b" --jq '"\(.state) \(.id)"' | tr -d '\r')"
  if [ -z "$info" ]; then echo "FAILED reading #$b" >&2; rc=1; continue; fi
  if [ "${info%% *}" != open ]; then echo "skipped: #$b is closed, so it does not block #$n"; continue; fi
  gh api -X POST "$api/$n/dependencies/blocked_by" -F issue_id="${info##* }" --silent ||
    { echo "FAILED linking #$n blocked by #$b" >&2; rc=1; }
done

now="$(gh api "$api/$n/dependencies/blocked_by" --paginate --jq '.[].number' | tr -d '\r' | sed 's/^/#/' | tr '\n' ' ')"
echo "#$n blocked by: ${now:-nothing}"
exit $rc
