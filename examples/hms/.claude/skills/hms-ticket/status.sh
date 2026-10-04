#!/usr/bin/env bash
# Set the Status of HMS issues / PRs on the team's GitHub Project board, adding them to the board
# first when they aren't on it yet. Shared by hms-ticket, hms-feature, hms-debug, hms-ship and
# hms-announce.
#
# Usage: bash .claude/skills/hms-ticket/status.sh "<Status>" <ref>...
#   <Status>  a Status option on the board, matched case-insensitively ("In progress",
#             "In review", "Ready to test"); "-" only puts the item on the board
#   <ref>     backend#53 · appzad-org/webapp#38 · #53 (= backend) · an issue or PR URL
#
# The board is $HMS_PROJECT when set, else the org's only open project.
# Needs the gh "project" scope (once): gh auth refresh -s project
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

OWNER=appzad-org
PROJECT="${HMS_PROJECT:-}"

if [ $# -lt 2 ]; then
  echo 'usage: status.sh "<Status>|-" <ref>...' >&2
  exit 2
fi
status="$1"
shift

# Every gh call below needs the project scope; say so plainly instead of a raw GraphQL error.
fail_gh() {
  case "$2" in
    *scope*) echo "needs: gh auth refresh -s project" >&2 ;;
    *) echo "FAILED $1: ${2%%$'\n'*}" >&2 ;;
  esac
  exit 1
}

if [ -z "$PROJECT" ]; then
  open="$(gh project list --owner "$OWNER" --format json \
    --jq '[.projects[] | select(.closed | not) | .number | tostring] | join(" ")' 2>&1)" ||
    fail_gh "project list" "$open"
  case "$(echo $open | wc -w | tr -d ' ')" in
    1) PROJECT="$open" ;;
    0) echo "FAILED no open project under $OWNER" >&2; exit 1 ;;
    *) echo "FAILED several open projects ($open): set HMS_PROJECT=<number>" >&2; exit 1 ;;
  esac
fi

pid="$(gh project view "$PROJECT" --owner "$OWNER" --format json --jq .id 2>&1)" ||
  fail_gh "project view $PROJECT" "$pid"

fid=""
oid=""
name=""
if [ "$status" != "-" ]; then
  want="$(printf '%s' "$status" | tr '[:upper:]' '[:lower:]')"
  options="$(gh project field-list "$PROJECT" --owner "$OWNER" --format json \
    --jq '.fields[] | select(.name == "Status") | .id as $f | .options[] | "\($f) \(.id) \(.name)"' 2>&1)" ||
    fail_gh "field-list $PROJECT" "$options"
  while read -r f o n; do
    if [ "$(printf '%s' "$n" | tr '[:upper:]' '[:lower:]')" = "$want" ]; then
      fid="$f"; oid="$o"; name="$n"
    fi
  done <<EOF
$options
EOF
  if [ -z "$oid" ]; then
    echo "FAILED no Status option \"$status\" on project $PROJECT; options:" >&2
    printf '%s\n' "$options" | cut -d' ' -f3- | sed 's/^/  /' >&2
    exit 1
  fi
fi

rc=0
for ref in "$@"; do
  if [[ "$ref" =~ github\.com/[^/]+/([^/]+)/(issues|pull)/([0-9]+) ]]; then
    repo="${BASH_REMATCH[1]}"; n="${BASH_REMATCH[3]}"
  elif [[ "$ref" =~ ^([^/#]+/)?([^/#]+)#([0-9]+)$ ]]; then
    repo="${BASH_REMATCH[2]}"; n="${BASH_REMATCH[3]}"
  elif [[ "$ref" =~ ^#?([0-9]+)$ ]]; then
    repo="backend"; n="${BASH_REMATCH[1]}"
  else
    echo "$ref  FAILED not a ref (use backend#53 or a URL)"; rc=1; continue
  fi
  label="$repo#$n"

  # The issues endpoint answers for PRs too; html_url is the /issues/ or /pull/ URL.
  if ! url="$(gh api "repos/$OWNER/$repo/issues/$n" --jq .html_url 2>/dev/null)"; then
    echo "$label  FAILED not found in $OWNER/$repo"; rc=1; continue
  fi
  # Adding an item that is already on the board returns the existing item.
  if ! item="$(gh project item-add "$PROJECT" --owner "$OWNER" --url "$url" --format json --jq .id 2>&1)"; then
    case "$item" in *scope*) fail_gh "item-add" "$item" ;; esac
    echo "$label  FAILED add to board: ${item%%$'\n'*}"; rc=1; continue
  fi
  if [ "$status" = "-" ]; then
    echo "$label -> on the board"
    continue
  fi
  if err="$(gh project item-edit --id "$item" --project-id "$pid" --field-id "$fid" \
    --single-select-option-id "$oid" 2>&1 >/dev/null)"; then
    echo "$label -> $name"
  else
    echo "$label  FAILED set status: ${err%%$'\n'*}"; rc=1
  fi
done
exit $rc
