---
name: docs-sync
description: Bring the project's docs/ back in line with the code — progress/state.md vs merged PRs, the human-facing API reference vs the actual routes, and features with no doc. Use when status reports stale docs, after PRs merge, or when the user asks to refresh the docs.
allowed-tools: Read, Edit, Write, Grep, Glob, Bash(gh pr list *), Bash(gh pr view *), Bash(git -C * log *), Bash(git -C * show --stat *), Bash(bash *scripts/*.sh*)
---

# Docs sync

Code and git outrank docs (see `${CLAUDE_PLUGIN_ROOT}/reference/methodology.md`). Find where the
`docs/` lag behind the code, then make the **smallest** edits to catch them up. Never edit code.

## 1. Find the drift

If the project ships a drift-check script (named in `CLAUDE.md` / `docs/development/workflow.md`), run
it. Otherwise check by hand:

- **Merged work vs `docs/progress/state.md`:** take its "last verified" date, then per repo
  `gh pr list --repo <owner/repo> --state merged --search "merged:>=<date>"`.
- **API reference vs routes:** list the routes from the code (the framework's route
  decorators/registrations; `grep` them) and diff against the project's API table (often a README).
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
