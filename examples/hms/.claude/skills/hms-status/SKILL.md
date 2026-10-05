---
name: hms-status
description: Report HMS project status — what's built vs. planned and recent changes across ALL HMS repos (backend, webapp, roadmap, ai-engineering-kit). Syncs each clean repo to develop first. Use when the user asks where the project stands, what's done, what's next, or for a quick status/summary.
allowed-tools: Read, Bash(bash .claude/skills/hms-status/sync-repos.sh*), Bash(git -C * stash *), Bash(git -C * checkout *), Bash(git -C * pull --ff-only*)
---

# HMS status

Give a concise status. Keep it cheap: one script call, one doc read, then report.

## 0. Sync every repo (one call)

From the HMS root run:

```
bash .claude/skills/hms-status/sync-repos.sh
```

It auto-discovers every git repo under the HMS root (no hardcoded list) and, per repo, fetches and then:
- **clean, on the default branch** → `pull --ff-only`
- **clean, on another branch** → switches to the default branch and pulls
- **dirty** → touches nothing, reports `DIRTY`

It prints a table (repo · result · detail · ahead/behind), the last 5 commits per repo, and whether the
kit's `examples/hms` has drifted from the live HMS root.

For each `DIRTY` repo, **ask the user** what to do (stash, commit, stay on the branch, or skip). Never
switch or pull a dirty repo on your own; carry on with the report for the others. For `FAILED` rows
(e.g. a pull that can't fast-forward), report the error; don't force anything.

## 1. Read `docs/progress/state.md`

The built-vs-planned index and known follow-ups. Primary source for the report.

## 2. Report, briefly

- **Repos:** one line per repo from the table (what the sync did; anything dirty or failed).
- **Built:** the working feature areas (from `state.md`).
- **Not built yet / next candidates:** from `state.md`, and where the roadmap phase sits.
- **Open follow-ups:** the recorded items (e.g. rotate the committed Clerk secret).

**Staleness:** if the commit log shows merged work that `state.md` doesn't list, or the script reports
kit-example drift, say so and offer `/hms-docs-sync` (stale docs) or `/hms-sync` (kit drift; it syncs
both ways). Don't silently trust the doc (code and git rank higher in the source-of-truth hierarchy).
