#!/usr/bin/env bash
# board.sh — put GitHub issues / PRs on a GitHub Project board, and optionally set their Status.
#
# Usage: bash <ticket skill dir>/scripts/board.sh <owner>/<number> "<Status>|-" <issue-or-PR URL>...
#   <owner>/<number>  the board (the project's `tickets.board` setting), e.g. my-org/1
#   <Status>          a Status option on the board, matched case-insensitively ("In progress");
#                     "-" only adds the item with the board's default status
#   <URL>             https://github.com/<owner>/<repo>/issues/<n> or …/pull/<n>
#
# Needs the gh CLI with the "project" scope (once): gh auth refresh -s project
# Exit: 0 all done · 1 something failed (each line says what) · 2 usage
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

if [ $# -lt 3 ] || [ "${1#*/}" = "$1" ]; then
  echo 'usage: board.sh <owner>/<number> "<Status>|-" <issue or PR URL>...' >&2
  exit 2
fi
OWNER="${1%%/*}"; PROJECT="${1##*/}"; status="$2"; shift 2
command -v gh >/dev/null 2>&1 || { echo "FAILED gh is not installed" >&2; exit 1; }

# Every gh call below needs the project scope; say so plainly instead of a raw GraphQL error.
fail_gh() {
  case "$2" in
    *scope*) echo "needs: gh auth refresh -s project" >&2 ;;
    *) echo "FAILED $1: ${2%%$'\n'*}" >&2 ;;
  esac
  exit 1
}

pid="$(gh project view "$PROJECT" --owner "$OWNER" --format json --jq .id 2>&1)" ||
  fail_gh "project view $OWNER/$PROJECT" "$pid"

fid="" oid="" name=""
if [ "$status" != "-" ]; then
  want="$(printf '%s' "$status" | tr '[:upper:]' '[:lower:]')"
  options="$(gh project field-list "$PROJECT" --owner "$OWNER" --format json \
    --jq '.fields[] | select(.name == "Status") | .id as $f | .options[] | "\($f) \(.id) \(.name)"' 2>&1)" ||
    fail_gh "field-list $PROJECT" "$options"
  while read -r f o n; do
    if [ "$(printf '%s' "$n" | tr '[:upper:]' '[:lower:]')" = "$want" ]; then fid="$f"; oid="$o"; name="$n"; fi
  done <<EOF
$options
EOF
  if [ -z "$oid" ]; then
    echo "FAILED no Status option \"$status\" on $OWNER/$PROJECT; options:" >&2
    printf '%s\n' "$options" | cut -d' ' -f3- | sed 's/^/  /' >&2
    exit 1
  fi
fi

rc=0
for url in "$@"; do
  case "$url" in
    https://github.com/*/*/issues/[0-9]*|https://github.com/*/*/pull/[0-9]*) ;;
    *) echo "$url  FAILED not an issue or PR URL"; rc=1; continue ;;
  esac
  # Adding an item that is already on the board returns the existing item.
  if ! item="$(gh project item-add "$PROJECT" --owner "$OWNER" --url "$url" --format json --jq .id 2>&1)"; then
    case "$item" in *scope*) fail_gh "item-add" "$item" ;; esac
    echo "$url  FAILED add to board: ${item%%$'\n'*}"; rc=1; continue
  fi
  if [ "$status" = "-" ]; then echo "$url -> on the board"; continue; fi
  if err="$(gh project item-edit --id "$item" --project-id "$pid" --field-id "$fid" \
    --single-select-option-id "$oid" 2>&1 >/dev/null)"; then
    echo "$url -> $name"
  else
    echo "$url  FAILED set status: ${err%%$'\n'*}"; rc=1
  fi
done
exit $rc
