---
name: dev
description: Start, stop, restart, or check the project's local dev servers, with a preflight (required .env keys, dependency installs, migrations or other checks) and health checks, all driven by the dev settings in the project's entry file. Use when the user says run, start, stop or restart the app, asks "is it running", or before anything that needs the app up (a browser walk-through, manual testing).
license: MIT
compatibility: Requires bash, plus lsof and curl for port and health checks (standard on macOS and most Linux). The servers are whatever the project's Kit settings describe under dev.<name>.*.
allowed-tools: Read, Bash(bash *dev/scripts/dev.sh*), Bash(tail *)
---

# Dev servers

**Project playbook.** If the project has `docs/kit/dev.md` (or the folder the `playbooks` Kit
setting names), read it first: it is this skill tailored to the project by the `setup` skill, and
its steps, paths, commands and rules win over this file's defaults where they differ.

Run from the project root:

```
bash <skill-dir>/scripts/dev.sh <up|down|restart|status|preflight|list> [server...]
```

`<skill-dir>` is the folder this `SKILL.md` was loaded from: the script is
[scripts/dev.sh](scripts/dev.sh). Pick the action from the request: "run/start" → `up`, "restart" →
`restart`, "stop" → `down`, "is it running?" → `status`, "is my environment ready?" → `preflight`.
No action → `status`. Name servers to act on only some ("restart the backend" → `restart backend`).

## Where the servers come from

The `dev.<name>.*` keys in the `Kit settings` block of the project's entry file (`AGENTS.md`, or
`CLAUDE.md` / `GEMINI.md`): `cmd` (required), `dir`, `port`, `health`, `env`, `install`,
`preflight`, plus `dev.order` and `app-url`. If the script reports `none` (exit 3), nothing is
configured. Read the entry file's "Key commands", propose the `dev.*` lines, and add them after the
user confirms, or suggest re-running the `setup` skill. Don't guess a start command.

## What the script does

- **Preflight** (`up`, or `preflight` alone, which starts nothing): the named `.env` keys exist and
  are non-empty (checked by name; values are never printed), the install command runs when a lockfile
  changed since the last install, then the preflight command runs (a database check, migrations).
- **Start:** each server detached in its own process group; logs and pids in `.dev-logs/`. Servers
  already listening on their port are left alone.
- **Health:** waits for each port, then polls the health URL until it answers an expected code.
- **Stop:** kills only its own process groups and whatever listens on the configured ports. It never
  matches by process name, so other projects' servers are safe.

## Report

Relay the `ok` / `FAIL` / `WARN` lines plainly. On `FAIL`, show the last lines of the named log
(`tail -30 .dev-logs/<name>.log`) and say what to fix. Don't edit code to get past a preflight
failure: a missing `.env` key or a stopped database is the user's to fix, so say which one. If
`.dev-logs/` isn't in `.gitignore`, mention it once.

If the app sits behind a sign-in, a browser check stops at the sign-in page unless the user is
already signed in in their own browser. Ask them to sign in; never type credentials.
