#!/usr/bin/env bash
# file-bundle.sh — file a tracker issue plus its sub-issues from a folder of markdown drafts, link
# them as GitHub sub-issues, add "blocked by" links, and put them all on the project's board.
# Used by the epic and triage skills; the draft format is in their references/templates.md.
#
# Usage: bash <skill dir>/scripts/file-bundle.sh [--dry-run|--update] [--root DIR] [--repo OWNER/NAME] <dir>
#   <dir>/00-tracker.md is the tracker; <dir>/01-*.md, 02-*.md, ... are the sub-issues, in order.
#   Each file: header lines, a line "---", then the issue body. Headers:
#     title:      required
#     owners:     GitHub logins, space-separated (required when tickets.owners-required is true)
#     priority:   high|medium|low (required when tickets.priority is required; filed as a label
#                 "<tickets.priority-prefix><level>", default prefix "priority: ")
#     label:      optional; default the feature label (second word of tickets.labels)
#     blocked-by: optional, only for a hard wait: {{N}} for a part of this bundle, #<number> for
#                 any other open issue
#   Bodies say {{T}} for the tracker and {{1}}..{{N}} for sub-issues; each becomes #<number>.
#   (none)     create every issue, fill in the numbers, link, add blocked-by links, board them
#   --dry-run  check headers, placeholders and attribution, print the plan, create nothing
#   --update   rewrite titles, bodies, assignees and priority of the issues in <dir>/created.txt,
#              and add any missing sub-issue or blocked-by link (never removes a blocked-by link)
# Repo: --repo, else the tickets.repo Kit setting (must be owner/name, not per-repo).
# Board: the tickets.board Kit setting, when set. Writes <dir>/created.txt (file<TAB>number).
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$PWD"; REPO=""; mode=create
while [ $# -gt 1 ]; do
  case "$1" in
    --dry-run) mode=dry; shift ;;
    --update) mode=update; shift ;;
    --root) ROOT="$2"; shift 2 ;;
    --repo) REPO="$2"; shift 2 ;;
    *) break ;;
  esac
done
dir="${1:?usage: file-bundle.sh [--dry-run|--update] [--root DIR] [--repo OWNER/NAME] <dir>}"
dir="${dir%/}"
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

[ -n "$REPO" ] || REPO="$(setting tickets.repo)"
case "$REPO" in
  */*) ;;
  *) echo "error: no target repo: pass --repo owner/name (tickets.repo is '${REPO:-unset}')" >&2; exit 2 ;;
esac
BOARD="$(setting tickets.board)"
PRIORITY="$(setting tickets.priority none)"
PREFIX="$(setting tickets.priority-prefix 'priority: ')"
# The prefix may end in a space, which the reader trims: restore it when it ends with ':'.
case "$PREFIX" in *:) PREFIX="$PREFIX " ;; esac
OWNERS_REQUIRED="$(setting tickets.owners-required false)"
labels="$(setting tickets.labels 'bug enhancement')"
DEFAULT_LABEL="$(printf '%s' "$labels" | awk '{print $2}')"
[ -n "$DEFAULT_LABEL" ] || DEFAULT_LABEL=enhancement

[ -f "$dir/00-tracker.md" ] || { echo "error: $dir/00-tracker.md not found" >&2; exit 2; }
files=("$dir/00-tracker.md")
for f in "$dir"/[0-9][0-9]-*.md; do
  [ -f "$f" ] && [ "$f" != "$dir/00-tracker.md" ] && files+=("$f")
done
subs=$(( ${#files[@]} - 1 ))
[ "$subs" -ge 1 ] || { echo "error: no sub-issue files (01-*.md, ...) in $dir" >&2; exit 2; }

meta() { sed -n '1,/^---$/p' "$1" | sed -n "s/^$2:[[:space:]]*//p" | head -1 | tr -d '\r'; }
body() { sed '1,/^---$/d' "$1"; }

# Check every file before touching GitHub.
bad=0
for i in "${!files[@]}"; do
  f="${files[$i]}"
  if ! grep -q '^---' "$f"; then echo "error: $f: no '---' line after the header"; bad=1; continue; fi
  [ -n "$(meta "$f" title)" ] || { echo "error: $f: no 'title:' line"; bad=1; }
  if [ "$OWNERS_REQUIRED" = true ] && [ -z "$(meta "$f" owners)" ]; then
    echo "error: $f: no 'owners:' line (tickets.owners-required is true)"; bad=1
  fi
  p="$(meta "$f" priority)"
  case "$p" in
    high|medium|low) ;;
    '') [ "$PRIORITY" = required ] && { echo "error: $f: no 'priority:' line (tickets.priority is required)"; bad=1; } ;;
    *) echo "error: $f: 'priority:' must be high, medium or low"; bad=1 ;;
  esac
  # Only {{T}} and {{<digits>}} are placeholders; other {{...}} (e.g. a template language) is left alone.
  for ph in $(body "$f" | grep -oE '\{\{(T|[0-9]+)\}\}' | sort -u); do
    k="${ph#\{\{}"; k="${k%\}\}}"
    if [ "$k" != T ] && { [ "$k" -lt 1 ] || [ "$k" -gt "$subs" ]; }; then
      echo "error: $f: $ph is not {{T}} or {{1}}..{{$subs}}"; bad=1
    fi
  done
  for t in $(meta "$f" blocked-by); do
    case "$t" in
      '{{'*'}}')
        k="${t#\{\{}"; k="${k%\}\}}"
        case "$k" in
          '' | *[!0-9]*) echo "error: $f: blocked-by: $t is not {{1}}..{{$subs}} or #<number>"; bad=1 ;;
          *) if [ "$k" -lt 1 ] || [ "$k" -gt "$subs" ] || [ "$k" -eq "$i" ]; then
               echo "error: $f: blocked-by: $t must be another part, {{1}}..{{$subs}}"; bad=1
             fi ;;
        esac ;;
      *) case "${t#\#}" in
           '' | *[!0-9]*) echo "error: $f: blocked-by: $t is not {{1}}..{{$subs}} or #<number>"; bad=1 ;;
         esac ;;
    esac
  done
  if [ "$(setting attribution none)" = none ] && body "$f" | grep -qiE 'generated with|co-authored-by'; then
    echo "error: $f: AI attribution in the body (attribution: none)"; bad=1
  fi
done
[ "$bad" -eq 0 ] || exit 1

echo "Repo: $REPO${BOARD:+   Board: $BOARD}"
for i in "${!files[@]}"; do
  f="${files[$i]}"
  if [ "$i" -eq 0 ]; then key=tracker; else key="{{$i}}"; fi
  label="$(meta "$f" label)"; p="$(meta "$f" priority)"
  printf '%-8s %s  [%s] (%s%s)\n' "$key" "$(meta "$f" title)" "$(meta "$f" owners)" "${label:-$DEFAULT_LABEL}" "${p:+, priority: $p}"
  bl="$(meta "$f" blocked-by)"
  [ -n "$bl" ] && echo "         blocked by: $bl"
done
[ "$mode" = dry ] && { echo "dry run: nothing created"; exit 0; }

created="$dir/created.txt"
tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
nums=()

if [ "$mode" = update ]; then
  [ -f "$created" ] || { echo "error: $created not found; file the bundle first" >&2; exit 1; }
  for i in "${!files[@]}"; do
    name="$(basename "${files[$i]}")"
    n="$(awk -F'\t' -v f="$name" '$1 == f { print $2 }' "$created" | tr -d '\r')"
    [ -n "$n" ] || { echo "error: $name is not in $created (a new part: create it by hand, then add the line)" >&2; exit 1; }
    nums[$i]="$n"
  done
else
  [ -f "$created" ] && { echo "error: already filed (see $created); use --update" >&2; exit 1; }
  for i in "${!files[@]}"; do
    f="${files[$i]}"
    label="$(meta "$f" label)"; p="$(meta "$f" priority)"
    args=(--label "${label:-$DEFAULT_LABEL}")
    [ -n "$p" ] && args+=(--label "$PREFIX$p")
    for o in $(meta "$f" owners); do args+=(--assignee "$o"); done
    body "$f" > "$tmp"
    if ! url="$(gh issue create --repo "$REPO" --title "$(meta "$f" title)" "${args[@]}" --body-file "$tmp")"; then
      echo "FAILED creating $f; the ones above are in $created" >&2; exit 1
    fi
    nums[$i]="${url##*/}"
    printf '%s\t%s\n' "$(basename "$f")" "${nums[$i]}" >> "$created"
    echo "created #${nums[$i]} $(basename "$f")"
  done
fi

# Fill in the numbers (and, on --update, the title, exact assignees and priority label).
script="s/{{T}}/#${nums[0]}/g"
for (( j = 1; j <= subs; j++ )); do script="$script;s/{{$j}}/#${nums[$j]}/g"; done
rc=0
for i in "${!files[@]}"; do
  f="${files[$i]}"; n="${nums[$i]}"
  body "$f" | sed "$script" > "$tmp"
  args=(--body-file "$tmp")
  if [ "$mode" = update ]; then
    owners=" $(meta "$f" owners) "
    args+=(--title "$(meta "$f" title)")
    for c in $(gh issue view "$n" --repo "$REPO" --json assignees --jq '.assignees[].login'); do
      case "$owners" in *" $c "*) ;; *) args+=(--remove-assignee "$c") ;; esac
    done
    for o in $owners; do args+=(--add-assignee "$o"); done
    p="$(meta "$f" priority)"
    if [ -n "$p" ]; then
      want="$PREFIX$p"
      while IFS= read -r l; do
        [ -n "$l" ] && [ "$l" != "$want" ] && args+=(--remove-label "$l")
      done <<EOF
$(gh issue view "$n" --repo "$REPO" --json labels --jq ".labels[].name | select(startswith(\"$PREFIX\"))")
EOF
      args+=(--add-label "$want")
    fi
  fi
  gh issue edit "$n" --repo "$REPO" "${args[@]}" >/dev/null || { echo "FAILED editing #$n"; rc=1; }
done

# Link the sub-issues under the tracker (skips ones already linked).
linked=" $(gh api "repos/$REPO/issues/${nums[0]}/sub_issues" --paginate --jq '.[].number' 2>/dev/null | tr '\n' ' ') "
for (( j = 1; j <= subs; j++ )); do
  case "$linked" in *" ${nums[$j]} "*) continue ;; esac
  id="$(gh api "repos/$REPO/issues/${nums[$j]}" --jq .id)" &&
    gh api -X POST "repos/$REPO/issues/${nums[0]}/sub_issues" -F sub_issue_id="$id" >/dev/null ||
    { echo "FAILED linking #${nums[$j]} under #${nums[0]}"; rc=1; }
done

# Blocked-by links from each "blocked-by:" header (adds the missing ones, never removes).
for i in "${!files[@]}"; do
  bl="$(meta "${files[$i]}" blocked-by)"
  [ -n "$bl" ] || continue
  blockers=()
  for t in $bl; do
    case "$t" in
      '{{'*'}}') k="${t#\{\{}"; blockers+=("${nums[${k%\}\}}]}") ;;
      *) blockers+=("$t") ;;
    esac
  done
  bash "$HERE/blocked-by.sh" "$REPO" "${nums[$i]}" "${blockers[@]}" || rc=1
done

if [ -n "$BOARD" ]; then
  urls=()
  for n in "${nums[@]}"; do urls+=("https://github.com/$REPO/issues/$n"); done
  bash "$HERE/board.sh" "$BOARD" - "${urls[@]}" || echo "(board: not updated, see above)"
fi

echo
echo "Tracker: https://github.com/$REPO/issues/${nums[0]}"
for (( j = 1; j <= subs; j++ )); do
  p="$(meta "${files[$j]}" priority)"
  echo "  #${nums[$j]}  [$(meta "${files[$j]}" owners)]${p:+  ($p)}  $(meta "${files[$j]}" title)"
done
exit $rc
