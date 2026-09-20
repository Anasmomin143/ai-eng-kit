---
name: status
description: Report project status — what's built vs. planned, the current phase, and recent changes. Use when the user asks where the project stands, what's done, what's next, or for a quick status/summary. Read-only and cheap.
allowed-tools: Read, Bash(cd *), Bash(git status), Bash(git log *), Bash(git -C * status), Bash(git -C * log *)
---

# Status

Give a concise status. Keep it cheap — this is a read, not an investigation.

1. **Read `docs/progress/state.md`** — the built-vs-planned index and known follow-ups. This is the
   primary source. (If the project doesn't have one, orient from `CLAUDE.md` + the git log instead.)

2. **Check recent activity** in the project's repo(s) — don't read diffs, just orient:
   ```
   git log --oneline -8 && git status -s
   ```
   For a multi-repo project, run this per repo (e.g. `git -C <repo> log --oneline -8`). `CLAUDE.md`'s repo
   map lists them.

3. **Report**, briefly:
   - **Built:** the working feature areas (from `progress/state.md`).
   - **Current branch / uncommitted work:** per repo, if any.
   - **Not built yet / next candidates:** from `progress/state.md` and where the plan/phase sits.
   - **Open follow-ups:** any recorded items.

If `docs/progress/state.md` looks out of date versus the git log, say so and offer to refresh it — don't
silently trust it (code and git rank higher in the source-of-truth hierarchy).
