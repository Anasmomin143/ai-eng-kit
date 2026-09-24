---
name: hms-dev
description: Start, stop, restart, or check the HMS dev servers (backend :8080, webapp :3000) with a preflight (env keys, Postgres, lockfile, Prisma migrations) and health checks. Use when the user says run/start/restart the app, "is it running", or before anything that needs the app up (screenshots, manual testing).
argument-hint: [up|down|restart|status]
allowed-tools: Read, Bash(bash .claude/skills/hms-dev/dev.sh*), Bash(tail *)
---

# HMS dev servers

Run from the HMS root:

```
bash .claude/skills/hms-dev/dev.sh <up|down|restart|status>
```

Pick the action from the request: "run/start" → `up`, "restart" → `restart`, "stop" → `down`,
"is it running?" → `status`. No argument → `status`.

What the script does:
- **Preflight** (`up`): required `.env` keys present in both repos (checked by name, values never
  printed), Postgres reachable, dependencies installed, webapp `pnpm-lock.yaml` in sync with
  `package.json`, `prisma generate` + `migrate deploy`.
- **Start**: each server detached in its own process group; logs and pids in `HMS/.dev-logs/`.
  Already-running servers are left alone.
- **Health**: waits for the ports, then polls until backend answers 401 (up, Clerk guard on) and the
  webapp answers 307/200.
- **Stop**: kills only its own process groups and whatever listens on :8080/:3000. Never matches by
  process name, so other projects' dev servers are safe.

Report the script's `ok`/`FAIL`/`WARN` lines plainly. On `FAIL`, show the last lines of the named log
(`tail -30 .dev-logs/<name>.log`) and say what to fix. Don't edit code to get past a preflight
failure. A missing `.env` key or stopped Postgres is the user's to fix; say which one.

The app is behind Clerk sign-in, so a browser check stops at the sign-in page unless the user is
already logged in (e.g. in their own Chrome). Don't enter credentials.
