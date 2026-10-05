#!/usr/bin/env bash
# Start / stop / check the HMS dev servers (backend :8080, webapp :5173).
#
#   bash .claude/skills/hms-dev/dev.sh up        # preflight, migrate, start both, health-check
#   bash .claude/skills/hms-dev/dev.sh down      # stop only what runs on :8080 / :5173
#   bash .claude/skills/hms-dev/dev.sh restart
#   bash .claude/skills/hms-dev/dev.sh status
#   bash .claude/skills/hms-dev/dev.sh preflight # env, Postgres, deps, Prisma; starts nothing
#
# Servers run detached in their own process groups; logs and pids go to
# $HMS_DEV_DIR (default: <HMS root>/.dev-logs). Never prints .env values.
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail
set -m # background jobs get their own process group, so `down` can stop the whole tree

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
DIR="${HMS_DEV_DIR:-$ROOT/.dev-logs}"
mkdir -p "$DIR"

BACKEND_PORT=8080
WEBAPP_PORT=5173
BACKEND_ENV_KEYS="PORT RDB_HOST RDB_PORT RDB_NAME RDB_USER RDB_PASSWORD CLERK_SECRET_KEY CLERK_AUTHORIZED_PARTIES"
WEBAPP_ENV_KEYS="NEXT_PUBLIC_API_URL NEXT_PUBLIC_CLERK_PUBLISHABLE_KEY CLERK_SECRET_KEY"

if command -v pnpm >/dev/null 2>&1; then PNPM="pnpm"; else PNPM="corepack pnpm"; fi

say() { printf '%s\n' "$*"; }
fail() { say "FAIL  $*"; exit 1; }
listener() { lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | head -1; }

# Checks a key is present and non-empty in an env file, by name only.
check_env() {
  local file="$1" keys="$2" missing=""
  [ -f "$file" ] || fail "$file is missing"
  for k in $keys; do
    grep -qE "^${k}=.+" "$file" || missing="$missing $k"
  done
  [ -z "$missing" ] || fail "$file is missing:$missing"
}

env_value() { grep -E "^$2=" "$1" | head -1 | cut -d= -f2- | tr -d '"'"'"; }

preflight() {
  check_env "$ROOT/backend/.env" "$BACKEND_ENV_KEYS"
  check_env "$ROOT/webapp/.env" "$WEBAPP_ENV_KEYS"
  say "ok    .env keys present (backend, webapp)"

  local host port
  host="$(env_value "$ROOT/backend/.env" RDB_HOST)"
  port="$(env_value "$ROOT/backend/.env" RDB_PORT)"
  pg_isready -q -h "$host" -p "$port" || fail "Postgres not reachable at $host:$port (start it, e.g. brew services start postgresql)"
  say "ok    Postgres reachable at $host:$port"

  # npm ci when node_modules is missing or older than the lockfile (a pull brought new dependencies).
  local installed="$ROOT/backend/node_modules/.package-lock.json"
  if [ ! -e "$installed" ] || [ "$ROOT/backend/package-lock.json" -nt "$installed" ]; then
    (cd "$ROOT/backend" && npm ci >"$DIR/backend-install.log" 2>&1) ||
      fail "backend npm ci (see $DIR/backend-install.log)"
  fi
  (cd "$ROOT/webapp" && $PNPM install --frozen-lockfile --prefer-offline >"$DIR/webapp-install.log" 2>&1) \
    || fail "webapp: pnpm-lock.yaml is out of sync with package.json (see $DIR/webapp-install.log)"
  say "ok    dependencies installed, webapp lockfile in sync"

  (cd "$ROOT/backend" && npx prisma generate >"$DIR/prisma.log" 2>&1 && npx prisma migrate deploy >>"$DIR/prisma.log" 2>&1) \
    || fail "prisma generate/migrate deploy (see $DIR/prisma.log)"
  say "ok    Prisma client generated, migrations applied"
}

start() { # name port command...
  local name="$1" port="$2"; shift 2
  if [ -n "$(listener "$port")" ]; then
    say "skip  $name already listening on :$port"
    return
  fi
  nohup "$@" >"$DIR/$name.log" 2>&1 &
  echo $! >"$DIR/$name.pid"
  say "start $name (pid $!, log $DIR/$name.log)"
}

wait_port() { # name port
  local i=0
  while [ $i -lt 90 ]; do
    [ -n "$(listener "$2")" ] && return 0
    sleep 1; i=$((i + 1))
  done
  fail "$1 did not open :$2 within 90s (see $DIR/$1.log)"
}

# Polls a URL until it answers one of the expected codes (Next opens its port
# before the first compile finishes and briefly answers 404). Prints the code.
probe() { # url codes...
  local url="$1" code i=0; shift
  while [ $i -lt 30 ]; do
    code="$(curl -s -o /dev/null -w '%{http_code}' "$url")"
    for want in "$@"; do [ "$code" = "$want" ] && { echo "$code"; return; }; done
    sleep 1; i=$((i + 1))
  done
  echo "$code"
}

health() {
  local b w
  # /me, not /health: a 401 there proves both that the backend is up and that the Clerk guard is on.
  b="$(probe "http://localhost:$BACKEND_PORT/api/v1/me" 401)"
  w="$(probe "http://localhost:$WEBAPP_PORT/" 307 200)"
  # 401: backend up and the Clerk guard is on. 307/200: webapp up (redirects to sign-in or home).
  [ "$b" = "401" ] && say "ok    backend  http://localhost:$BACKEND_PORT/api/v1  ($b)" || say "WARN  backend answered $b (expected 401)"
  case "$w" in 200|307) say "ok    webapp   http://localhost:$WEBAPP_PORT  ($w)";; *) say "WARN  webapp answered $w (expected 307 or 200)";; esac
}

stop() { # name port
  local name="$1" port="$2" pid
  if [ -f "$DIR/$name.pid" ]; then
    pid="$(cat "$DIR/$name.pid")"
    kill -TERM -- "-$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null || true
    rm -f "$DIR/$name.pid"
  fi
  # Anything still holding our port (e.g. started outside this script).
  pid="$(listener "$port")"
  [ -n "$pid" ] && kill -TERM "$pid" 2>/dev/null
  local i=0
  while [ -n "$(listener "$port")" ] && [ $i -lt 15 ]; do sleep 1; i=$((i + 1)); done
  [ -z "$(listener "$port")" ] && say "stop  $name (:$port free)" || say "WARN  :$port still in use"
}

status() {
  for pair in "backend:$BACKEND_PORT" "webapp:$WEBAPP_PORT"; do
    local name="${pair%%:*}" port="${pair##*:}" pid
    pid="$(listener "$port")"
    [ -n "$pid" ] && say "up    $name :$port (pid $pid)" || say "down  $name :$port"
  done
  [ -n "$(listener $BACKEND_PORT)$(listener $WEBAPP_PORT)" ] && health
  say "logs  $DIR"
}

up() {
  preflight
  start backend "$BACKEND_PORT" npm --prefix "$ROOT/backend" run start:dev
  start webapp "$WEBAPP_PORT" $PNPM --dir "$ROOT/webapp" dev
  wait_port backend "$BACKEND_PORT"
  wait_port webapp "$WEBAPP_PORT"
  health
  say "logs  $DIR"
}

down() {
  stop backend "$BACKEND_PORT"
  stop webapp "$WEBAPP_PORT"
}

case "${1:-status}" in
  up) up ;;
  down) down ;;
  restart) down; up ;;
  status) status ;;
  preflight) preflight ;;
  *) say "usage: dev.sh up|down|restart|status|preflight"; exit 2 ;;
esac
