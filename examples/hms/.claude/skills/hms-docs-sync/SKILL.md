---
name: hms-docs-sync
description: Bring the HMS docs back in line with the code — progress/state.md vs merged PRs, the backend README endpoint table vs the controllers, missing feature docs, and the kit's versioned copy of the HMS root. Use when hms-status reports stale docs or kit drift, after PRs merge, or when the user asks to refresh/sync the docs.
allowed-tools: Read, Edit, Write, Grep, Glob, Bash(bash .claude/skills/hms-docs-sync/docs-check.sh*), Bash(bash ai-engineering-kit/scripts/sync-hms-example.sh*), Bash(gh pr view *), Bash(git -C * log *), Bash(git -C * show --stat *)
---

# HMS docs sync

Code and git outrank docs. This skill finds where the docs lag and makes the **smallest** edits to
catch them up. It never edits code.

## 1. Find the drift (one call, read-only)

```
bash .claude/skills/hms-docs-sync/docs-check.sh
```

It reports: (1) PRs merged since `state.md`'s "Last verified" date, (2) routes in code vs the
`backend/README.md` table, (3) backend modules no `docs/features/*.md` mentions, (4) the kit's
`examples/hms` vs the HMS root.

## 2. Fix, smallest doc first

- **Merged PRs →** `gh pr view <n> --repo <repo>` or `git -C <repo> show --stat <sha>` to learn what
  landed. Add or adjust the row in `docs/progress/state.md` (Built table / Not built yet). If a PR
  changed a convention, fix the matching `docs/*/conventions.md` line. Bump "Last verified against
  code" to today.
- **Route drift →** add or remove the README table row. Describe the route from its controller +
  DTO, not from memory.
- **Module without a feature doc →** infrastructure modules (`orgs`, `users`, `database`, `auth`) are
  covered by `docs/architecture/overview.md`; skip them. For a real feature module, write a short
  `docs/features/<module>.md` in the same shape as the others (behavior, where the code is, tests).
  Pointers and non-obvious rules only; no copied source.
- **Kit drift →** after the fixes above, run
  `bash ai-engineering-kit/scripts/sync-hms-example.sh`. It copies the HMS root into the kit (the only
  versioned copy of it). Those kit changes stay uncommitted; say so.

Show the user what you changed (file + one line each). Re-run `docs-check.sh` at the end and report
anything still open.
