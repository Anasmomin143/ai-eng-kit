---
name: review
description: Review pending changes against the project's quality gates before calling work done. Use after implementing a change, or when the user asks to review the diff. Checks correctness, architecture fit, isolation/security, performance, UX states, and regression risk — running the smallest verification that gives confidence.
license: MIT
allowed-tools: Read, Grep, Glob, Bash(cd *), Bash(git status), Bash(git diff *), Bash(npm run *), Bash(npm test *), Bash(npx *), Bash(pnpm *), Bash(yarn *), Bash(bun *), Bash(make *), Bash(bash *scripts/verify-ci.sh*)
---

# Review

Review the current diff (or the path/scope the user named when invoking this skill). Start with
`git diff` in the affected repo to see what actually changed, then check only the gates that apply.
Report findings most-important first; skip inapplicable gates silently. Ground the project-specific
expectations in its entry file (`AGENTS.md`, or `CLAUDE.md` / `GEMINI.md` when that is where its
instructions live) and `docs/*/conventions.md`.

## Gates

1. **Correctness** — satisfies the requirement and handles the obvious edge cases.
2. **Architecture fit** — matches the project's established patterns (module layout, contract shape,
   data-fetch/mutation pattern, import style); no new abstraction or infra that isn't needed; no boundary
   the project declared off-limits is crossed. Flag what could be deleted: a reinvented standard-library
   or framework feature, an unneeded dependency, a speculative abstraction, an option nobody uses (where,
   what to cut, what replaces it).
3. **Isolation / tenancy** (if the project is multi-tenant or has access boundaries) — every new/changed
   data access respects the isolation rule the project states (e.g. scoping every query by the tenant
   key); no client-supplied field can override server-derived identity/tenant; access re-checked where
   the project requires it.
4. **Type safety** — types correct and consistent; contract/wire shape matches the project's convention.
5. **Validation** — all external input validated per the project's convention; unknown fields handled.
6. **Security** — no secrets or personal/sensitive data (whatever kinds the entry file names) in logs
   or error messages; auth boundaries intact; no new committed
   secrets; input reaching the database goes through the project's safe layer (no string-built queries).
7. **Performance** — no N+1; no redundant fetches; list endpoints keep pagination; no needless re-renders/refetches.
8. **UX states** (frontend) — loading, error, empty, validation, and success paths handled per the
   project's pattern.
9. **Regression** — could this affect existing behavior (shared component/service, changed contract shape,
   changed error/validation shape another layer depends on)?

## Verify

Run the repo's `verify.<repo>` setting (the entry file's `Kit settings` block) or the project's
CI-mirroring script if it has one (e.g. `scripts/verify-ci.sh`). Otherwise run the
smallest confident set the project supports (lint, typecheck, the relevant tests; heavier
integration/e2e only when the change warrants it and the environment allows). Use check-only lint,
never an auto-fixing (`--fix`) script. Report real results.

## Output

A short list of issues (with `file:line`) ranked by severity, then the verification results, then a clear
verdict: ready, or what must change first. Don't invent issues to pad the list.
