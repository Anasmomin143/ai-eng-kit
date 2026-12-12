---
name: docs-sync
description: Bring the project's docs/ back in line with the code — progress/state.md vs merged PRs, the human-facing API reference vs the actual routes, and features with no doc. Use when status reports stale docs, after PRs merge, or when the user asks to refresh the docs.
license: MIT
compatibility: Requires a shell with git. Uses the GitHub CLI (gh) to list merged PRs when available; otherwise falls back to the git log.
allowed-tools: Read, Edit, Write, Grep, Glob, Bash(gh pr list *), Bash(gh pr view *), Bash(git -C * log *), Bash(git -C * show --stat *), Bash(bash *scripts/*.sh*)
---

# Docs sync

**Project playbook.** If the project has `docs/kit/docs-sync.md` (or the folder the `playbooks` Kit
setting names), read it first: it is this skill tailored to the project by the `setup` skill, and
its steps, paths, commands and rules win over this file's defaults where they differ.

Code and git outrank docs. Find where the `docs/` lag behind the code, then make the **smallest** edits
to catch them up. Never edit code.

## 1. Find the drift

If the project ships a drift-check script (`docs.drift-check` in the entry file's `Kit settings`, or
named in its prose or `docs/development/workflow.md`), run it. Otherwise check by hand:

- **Merged work vs `docs/progress/state.md`:** take its "last verified" date, then per repo (PRs
  merge into the `base-branch` setting, not always the default branch)
  `gh pr list --repo <owner/repo> --state merged --search "merged:>=<date>"` (without `gh`:
  `git -C <repo> log --merges --since=<date> --oneline` on the default branch).
- **API reference vs routes:** list the routes from the code (the framework's route
  decorators/registrations; search for them) and diff against the project's API table
  (`docs.api-reference`, often a README).
- **Features without a doc:** feature modules/areas in the code that no `docs/features/*.md`
  mentions (skip infrastructure that `docs/architecture/overview.md` covers).

## 2. Fix, smallest doc first

- Merged PR → a row in `state.md` (Built / Not built yet); a changed convention → its
  `docs/*/conventions.md` line. Bump "last verified" to today.
- Route drift → add/remove the API-table row, described from the code (handler + validation), not
  from memory.
- Missing feature doc → a short `docs/features/<name>.md` in the shape of the existing ones
  (behavior, where the code is, tests). Pointers and non-obvious rules only.
- If the project keeps a versioned copy of its AI docs elsewhere (a sync script), run it last.

List what you changed (file + one line each), re-check, and report anything still open.
