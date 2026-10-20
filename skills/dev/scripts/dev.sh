#!/usr/bin/env bash
# dev.sh — start / stop / check a project's local dev servers, as described by the `dev.<name>.*`
# keys in the project's Kit settings block (see the setup skill's references/settings.md).
#
# Usage (run from the project root, or pass --root):
#   bash <dev skill dir>/scripts/dev.sh up        [name...]   preflight, start, health-check
#   bash <dev skill dir>/scripts/dev.sh down      [name...]   stop only what this script or the port owns
#   bash <dev skill dir>/scripts/dev.sh restart   [name...]
#   bash <dev skill dir>/scripts/dev.sh status    [name...]
#   bash <dev skill dir>/scripts/dev.sh preflight [name...]   env keys, installs, preflight commands; starts nothing
#   bash <dev skill dir>/scripts/dev.sh list                  the servers the settings describe
# Options: --root DIR   the project root (default: the current directory)
#
# Servers run detached in their own process groups; logs and pids go to $AI_ENG_DEV_DIR (default
# <root>/.dev-logs — keep it in .gitignore). Never prints .env values. Never stops a process by name,
# only by the pid it started or by the configured port, so other projects' servers are safe.
# Exit: 0 ok · 1 a check or start failed · 2 usage · 3 no dev servers configured
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail
set -m # background jobs get their own process group, so `down` can stop the whole tree

ROOT="$PWD" ACTION="" NAMES=""
while [ $# -gt 0 ]; do
  case "$1" in
    --root) ROOT="${2:?--root needs a directory}"; shift ;;
    -h|--help) sed -n '2,/^# (bash/p' "${BASH_SOURCE[0]}" | sed -e 's/^# \{0,1\}//' -e '$d'; exit 0 ;;
    up|down|restart|status|preflight|list) [ -z "$ACTION" ] && ACTION="$1" || NAMES="$NAMES $1" ;;
    -*) echo "usage: dev.sh up|down|restart|status|preflight|list [name...] [--root DIR]" >&2; exit 2 ;;
    *) [ -z "$ACTION" ] && { echo "unknown action: $1" >&2; exit 2; }; NAMES="$NAMES $1" ;;
  esac
  shift
done
ACTION="${ACTION:-status}"
ROOT="$(cd "$ROOT" 2>/dev/null && pwd)" || { echo "error: no such directory" >&2; exit 2; }
DIR="${AI_ENG_DEV_DIR:-$ROOT/.dev-logs}"

# ---- settings (same reader as every kit script; schema: setup skill, references/settings.md)
block() {
  local f
  for f in "$ROOT/AGENTS.md" "$ROOT/CLAUDE.md" "$ROOT/GEMINI.md"; do
    [ -f "$f" ] || continue
    awk '/^```yaml kit-settings[[:space:]]*$/{on=1;next} on&&/^```/{exit} on' "$f"
  done
}
setting() {
  local k v
  k="$(printf '%s' "$1" | sed 's/[.[\*^$/]/\\&/g')"
  v="$(block | sed -n "s/^$k:[[:space:]]*//p" | sed 's/[[:space:]]#.*$//; s/[[:space:]]*$//' | head -n 1)"
  case "$v" in "<"*) v="" ;; esac
  printf '%s' "${v:-${2:-}}"
}

ALL="$(setting dev.order)"
[ -n "$ALL" ] || ALL="$(block | sed -n 's/^dev\.\([A-Za-z0-9_-]*\)\.cmd:.*/\1/p' | awk '!s[$0]++' | tr '\n' ' ')"
if [ -z "$(printf '%s' "$ALL" | tr -d ' ')" ]; then
  echo "none  no dev servers in the Kit settings (dev.<name>.cmd) of $ROOT/AGENTS.md"
  echo "      add them by hand or run the setup skill"
  exit 3
fi
if [ -n "$(printf '%s' "$NAMES" | tr -d ' ')" ]; then
  for n in $NAMES; do
    case " $ALL " in *" $n "*) ;; *) echo "unknown server: $n (configured: $ALL)" >&2; exit 2 ;; esac
  done
else
  NAMES="$ALL"
fi
mkdir -p "$DIR"

say() { printf '%s\n' "$*"; }
FAILED=0
bad() { say "FAIL  $*"; FAILED=1; }
listener() { [ -n "$1" ] && lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | head -n 1; }
sdir() { local d; d="$(setting "dev.$1.dir" "$1")"; [ "$d" = "." ] && echo "$ROOT" || echo "$ROOT/$d"; }

# Checks keys are present and non-empty in <dir>/.env, by name only.
check_env() { # name
  local keys file missing="" k
  keys="$(setting "dev.$1.env")"
  [ -n "$keys" ] || return 0
  file="$(sdir "$1")/.env"
  [ -f "$file" ] || { bad "$1: ${file#"$ROOT/"} is missing (needs: $keys)"; return 1; }
  for k in $keys; do grep -qE "^(export[[:space:]]+)?${k}=.+" "$file" || missing="$missing $k"; done
  [ -z "$missing" ] || { bad "$1: ${file#"$ROOT/"} is missing:$missing"; return 1; }
  say "ok    $1: .env keys present"
}

# Runs the install command only when a lockfile changed since the last successful install.
install() { # name
  local cmd d marker lf stale=0
  cmd="$(setting "dev.$1.install")"; [ -n "$cmd" ] || return 0
  d="$(sdir "$1")"; marker="$DIR/$1.installed"
  [ -e "$marker" ] || stale=1
  for lf in package-lock.json pnpm-lock.yaml yarn.lock bun.lockb bun.lock poetry.lock uv.lock Pipfile.lock requirements.txt Gemfile.lock composer.lock go.sum Cargo.lock; do
    [ -f "$d/$lf" ] && [ "$d/$lf" -nt "$marker" ] && stale=1
  done
  [ -d "$d/node_modules" ] || { [ -f "$d/package.json" ] && stale=1; }
  if [ "$stale" = 0 ]; then say "ok    $1: dependencies up to date"; return 0; fi
  if (cd "$d" && bash -c "$cmd") >"$DIR/$1-install.log" 2>&1; then
    touch "$marker"; say "ok    $1: installed ($cmd)"
  else
    bad "$1: install failed: $cmd (see ${DIR#"$ROOT/"}/$1-install.log)"; return 1
  fi
}

run_preflight() { # name
  local cmd; cmd="$(setting "dev.$1.preflight")"; [ -n "$cmd" ] || return 0
  if (cd "$(sdir "$1")" && bash -c "$cmd") >"$DIR/$1-preflight.log" 2>&1; then
    say "ok    $1: preflight ($cmd)"
  else
    bad "$1: preflight failed: $cmd (see ${DIR#"$ROOT/"}/$1-preflight.log)"; return 1
  fi
}

preflight_one() { # name
  [ -d "$(sdir "$1")" ] || { bad "$1: folder $(setting "dev.$1.dir" "$1") not found"; return 1; }
  check_env "$1" && install "$1" && run_preflight "$1"
}

start() { # name
  local name="$1" port cmd d
  port="$(setting "dev.$name.port")"; cmd="$(setting "dev.$name.cmd")"; d="$(sdir "$name")"
  if [ -n "$(listener "$port")" ]; then say "skip  $name already listening on :$port"; return; fi
  if [ -f "$DIR/$name.pid" ] && kill -0 "$(cat "$DIR/$name.pid")" 2>/dev/null && [ -z "$port" ]; then
    say "skip  $name already running (pid $(cat "$DIR/$name.pid"))"; return
  fi
  ( cd "$d" && exec nohup bash -c "exec $cmd" ) >"$DIR/$name.log" 2>&1 &
  echo $! >"$DIR/$name.pid"
  say "start $name (pid $!, log ${DIR#"$ROOT/"}/$name.log)"
}

wait_up() { # name
  local name="$1" port i=0 pid
  port="$(setting "dev.$name.port")"
  pid="$(cat "$DIR/$name.pid" 2>/dev/null)"
  if [ -z "$port" ]; then
    sleep 3
    kill -0 "$pid" 2>/dev/null && say "ok    $name running (no port configured to check)" ||
      bad "$name exited (see ${DIR#"$ROOT/"}/$name.log)"
    return
  fi
  while [ $i -lt 120 ]; do
    [ -n "$(listener "$port")" ] && return 0
    if [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null && [ -z "$(listener "$port")" ]; then
      bad "$name exited before opening :$port (see ${DIR#"$ROOT/"}/$name.log)"; return 1
    fi
    sleep 1; i=$((i + 1))
  done
  bad "$name did not open :$port within 120s (see ${DIR#"$ROOT/"}/$name.log)"
}

# Polls the health URL until it answers one of the expected codes (dev servers often open the port
# before the first compile finishes). Prints the last code.
health() { # name
  local spec url want code i=0 w
  spec="$(setting "dev.$1.health")"; [ -n "$spec" ] || return 0
  url="${spec%% *}"; want="${spec#"$url"}"; want="${want:- 200}"
  while [ $i -lt 45 ]; do
    code="$(curl -s -o /dev/null -m 5 -w '%{http_code}' "$url")"
    for w in $want; do [ "$code" = "$w" ] && { say "ok    $1 healthy  $url ($code)"; return 0; }; done
    sleep 1; i=$((i + 1))
  done
  say "WARN  $1 answered $code at $url (expected$want)"
}

stop() { # name
  local name="$1" port pid i=0
  port="$(setting "dev.$name.port")"
  if [ -f "$DIR/$name.pid" ]; then
    pid="$(cat "$DIR/$name.pid")"
    kill -TERM -- "-$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null || true
    rm -f "$DIR/$name.pid"
  fi
  if [ -z "$port" ]; then say "stop  $name"; return; fi
  pid="$(listener "$port")"   # anything still holding the port (e.g. started outside this script)
  [ -n "$pid" ] && kill -TERM "$pid" 2>/dev/null
  while [ -n "$(listener "$port")" ] && [ $i -lt 15 ]; do sleep 1; i=$((i + 1)); done
  [ -z "$(listener "$port")" ] && say "stop  $name (:$port free)" || say "WARN  :$port still in use"
}

status_one() { # name
  local name="$1" port pid
  port="$(setting "dev.$name.port")"
  if [ -n "$port" ]; then
    pid="$(listener "$port")"
    if [ -n "$pid" ]; then say "up    $name :$port (pid $pid)"; health "$name"; else say "down  $name :$port"; fi
  else
    pid="$(cat "$DIR/$name.pid" 2>/dev/null)"
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then say "up    $name (pid $pid)"; else say "down  $name"; fi
  fi
}

command -v lsof >/dev/null 2>&1 || say "WARN  lsof not installed: port checks and stop-by-port are off"

case "$ACTION" in
  list)
    for n in $ALL; do
      say "$n  dir=$(setting "dev.$n.dir" "$n")  port=$(setting "dev.$n.port" -)  cmd=$(setting "dev.$n.cmd")"
    done ;;
  preflight) for n in $NAMES; do preflight_one "$n"; done ;;
  status) for n in $NAMES; do status_one "$n"; done; say "logs  ${DIR#"$ROOT/"}" ;;
  down) for n in $NAMES; do stop "$n"; done ;;
  up|restart)
    if [ "$ACTION" = restart ]; then for n in $NAMES; do stop "$n"; done; fi
    for n in $NAMES; do preflight_one "$n" || break; done
    if [ "$FAILED" = 0 ]; then
      for n in $NAMES; do start "$n"; done
      for n in $NAMES; do wait_up "$n" && health "$n"; done
      url="$(setting app-url)"
      [ -n "$url" ] && say "open  $url"
    fi
    say "logs  ${DIR#"$ROOT/"}" ;;
esac
exit "$FAILED"
