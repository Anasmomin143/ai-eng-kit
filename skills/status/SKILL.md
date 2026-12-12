---
name: status
description: Report project status — what's built vs. planned, the current phase, and recent changes across the project's repo(s). Syncs each clean repo to the project's base branch first. Use when the user asks where the project stands, what's done, what's next, or for a quick status/summary.
license: MIT
compatibility: Requires a shell with git and bash. Without one, skip the sync step and report from docs/progress/state.md only.
allowed-tools: Read, Bash(bash *status/scripts/sync-repos.sh*), Bash(git -C * stash *), Bash(git -C * checkout *), Bash(git -C * pull --ff-only*)
---

# Status

**Project playbook.** If the project has `docs/kit/status.md` (or the folder the `playbooks` Kit
setting names), read it first: it is this skill tailored to the project by the `setup` skill, and
its steps, paths, commands and rules win over this file's defaults where they differ.

Give a concise status. Keep it cheap: one script call, one doc read, then report.

## 0. Sync the repo(s) (one call)

Run the script bundled with this skill, passing the project root:

```
bash <skill-dir>/scripts/sync-repos.sh <project-root>
```

`<skill-dir>` is the directory this `SKILL.md` was loaded from — the script is
[scripts/sync-repos.sh](scripts/sync-repos.sh) next to it. `<project-root>` defaults to the current
directory.

It syncs the repos named by `repos` in the entry file's `Kit settings` block, else the root repo,
or, in a multi-repo project, every git repo directly under the root (auto-discovered). Per repo it
fetches and picks the branch to sync: `base-branch.<repo>`, then `base-branch`, then the remote's
default branch (`origin/HEAD`). Then:
- **clean, on that branch** → `pull --ff-only`
- **clean, on another branch** → switches to it and pulls
- **dirty** → touches nothing, reports `DIRTY`

It prints a table (repo · result · detail · ahead/behind) and the last 5 commits per repo.

For each `DIRTY` repo, **ask the user** what to do (stash, commit, stay on the branch, or skip). Never
switch or pull a dirty repo on your own; keep going with the others. Report `FAILED` rows (e.g. a pull
that can't fast-forward) as they are; don't force anything.

## 1. Read `docs/progress/state.md`

The built-vs-planned index and known follow-ups; the primary source. (If the project doesn't have
one, orient from its entry file — `AGENTS.md`, or `CLAUDE.md` / `GEMINI.md` — plus the commit log
instead.)

## 2. Report, briefly

- **Repos:** one line per repo (what the sync did; anything dirty or failed).
- **Built:** the working feature areas.
- **Not built yet / next candidates:** from `state.md`, and where the plan/phase sits.
- **Open follow-ups:** any recorded items.

If the commit log shows merged work `state.md` doesn't list, say so and offer the `docs-sync` skill.
Don't silently trust it (code and git rank higher in the source-of-truth hierarchy).
