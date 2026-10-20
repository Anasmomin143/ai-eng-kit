---
name: feature
description: Build or change a feature end-to-end. Use when the user asks to implement, add, or modify functionality in this project. Runs the full workflow — route context, inspect existing code, plan, implement following the project's own conventions, verify, review, and update only affected docs.
license: MIT
allowed-tools: Read, Grep, Glob, Edit, Write, Bash(cd *), Bash(npm run *), Bash(npm test *), Bash(npx *), Bash(pnpm *), Bash(yarn *), Bash(bun *), Bash(make *), Bash(bash *scripts/verify-ci.sh*), Bash(git status), Bash(git diff *), Bash(git log *)
---

# Feature workflow

The request is the feature the user asked for when invoking this skill.

Follow these steps in order; **skip steps that don't apply** (a frontend-only change does no DB work).
Keep the change minimal and aligned with existing patterns — reuse before creating. "Entry file" below
means the project's `AGENTS.md` (or `CLAUDE.md` / `GEMINI.md` when that is where its instructions live);
"settings" means its `Kit settings` block (missing keys use the defaults the `setup` skill documents).

If the request names an issue (`#42`, a URL), read it first with `gh issue view` (in `tickets.repo`
when that setting names one repo): its acceptance criteria are the requirement.

1. **Route context.** Use the `context-router` skill to classify the request and load only the relevant
   files/docs (from the entry file + `docs/`). Do not read whole repos or the project's excluded dirs.

2. **Understand the requirement.** Restate it in one line. If it conflicts with a project boundary or a
   security/isolation rule stated in the entry file, **stop and explain** instead of implementing.

3. **Inspect existing implementation.** Read the actual code for the touched feature. Confirm current
   behavior from code, not docs. Note the conventions you must match (from the project's
   `docs/*/conventions.md`).

4. **Check plans/progress (cheap).** Is this already tracked in `docs/progress/state.md` (or the
   project's roadmap)? Note dependencies or conflicts. If it changes a planned assumption, plan to record
   that in `docs/progress/state.md`.

5. **Impact & plan.** Name which files change (endpoint? page? action? schema/migration?). Write a short
   plan. For anything non-trivial or multi-file, confirm the plan with the user before editing.

6. **Implement**, matching the project's conventions exactly (naming, module layout, contract shape,
   validation, error handling, data-fetch/mutation pattern, import style). Follow any isolation/tenancy
   rule the project states on every data access. Make schema/migration changes with the project's
   documented commands.

7. **Tests — proportional to risk.** Add/extend tests for security-sensitive or correctness-critical
   logic, mirroring the project's existing test pattern. Don't pad low-risk changes. If the project has
   no test framework for a layer, note whether a smoke test (through whatever browser-automation tool
   this environment offers) is warranted.

8. **Verify.** Run the repo's `verify.<repo>` setting from inside the repo, or the script that mirrors
   CI if the entry file names one (e.g. `scripts/verify-ci.sh`): it catches the environment gaps a
   hand-picked command list misses (lockfile drift, generated types). Otherwise run the smallest confident set (lint, typecheck, build, the
   relevant tests). When `ui-check` is `browser` and the change is user-visible, also walk through it
   with the `dev` skill and a browser tool (the `ship` skill describes the walkthrough), or leave it
   for `ship`. **Never verify with a lint script that auto-fixes** (`--fix`); it rewrites files
   and hides the errors. Use the check-only form. Report actual results; if something fails or was
   skipped, say so plainly.

9. **Review.** Apply the `review` skill's quality gates (correctness, architecture fit, isolation,
   security, performance, UX states, regression).

10. **Update only affected docs.** Feature behavior → `docs/features/*`; new architecture choice →
    a new `docs/decisions/*`; convention change → the matching `docs/*/conventions.md`; newly-built →
    `docs/progress/state.md`. Smallest edit; no source duplication. Update any human-facing API doc
    (e.g. a README endpoint table) the project keeps.

11. **Report.** What changed (files), what was verified (with results), what was skipped and why, and any
    doc updated. Then offer the `ship` skill to branch, commit, and open the draft PR(s).
