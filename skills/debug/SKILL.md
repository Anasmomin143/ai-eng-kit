---
name: debug
description: Diagnose and fix a bug by root cause. Use when the user reports a problem — an error, a wrong status code, a failing request, or a UI that misbehaves. Classifies the symptom to the likely layer, reproduces it, inspects the specific code path, fixes minimally, and verifies.
license: MIT
allowed-tools: Read, Grep, Glob, Edit, Bash(cd *), Bash(npm run *), Bash(npm test *), Bash(npx *), Bash(pnpm *), Bash(yarn *), Bash(bun *), Bash(make *), Bash(curl *), Bash(git log *), Bash(git diff *)
---

# Debug

The problem is the one the user described when invoking this skill.

If the problem is an issue (`#42`, a URL), read it first with `gh issue view`. If the app has to be
running to reproduce, the `dev` skill starts it from the project's settings.

Work from symptom → cause → minimal fix. Don't guess-edit; confirm the cause in code first. Use the
project's entry file (`AGENTS.md`, or `CLAUDE.md` / `GEMINI.md` when that is where its instructions live)
and `docs/` to interpret symptoms — many projects document their status-code and error conventions in
`docs/api/conventions.md`.

## Step 1 — classify the symptom

Map the symptom to the likely layer before opening files:

- **Auth failures (401)** → token/session verification; credentials/config.
- **Authorization/isolation (403 / 404-that-should-exist)** → access checks, tenant/ownership scoping —
  check what the project's docs say each status means (some projects return 404 for cross-tenant reads on purpose).
- **Bad request (400)** → validation / missing required header or field / contract mismatch.
- **Conflict (409)** → uniqueness/concurrency constraint.
- **Wrong/blank UI error** → a mismatch between the backend error shape and how the frontend parses it.
- **500** → an unhandled error, a bad query, or missing/invalid environment/config.
- **Empty/incorrect data** → over-filtering, wrong scope, or pagination.

Cross-reference the project's own documented conventions — they often name the exact meaning of each status.

## Step 2 — route context

Use the `context-router` skill to load only the files for that layer. Read the **actual** code path end
to end (request → handler → data layer, or page → action → API call).

## Step 3 — reproduce

Confirm the failure: a targeted request (e.g. `curl`), a failing test, or the exact UI step. State
expected vs. actual.

## Step 4 — fix minimally

Change the smallest thing that fixes the root cause. Preserve the project's conventions. Don't refactor
unrelated code. If the root cause is a design conflict with a stated project boundary or isolation rule,
stop and explain rather than working around it.

## Step 5 — verify

Re-run the reproduction; run the relevant tests and lint. Add a regression test if the bug was in
security-sensitive or correctness-critical logic.

## Step 6 — report

Root cause (with `file:line`), the fix, how you verified it, and whether a doc needs a one-line update
(e.g. a newly-discovered gotcha → the relevant `docs/*/conventions.md`). Offer the `ship` skill, which
posts the root cause and fix on the issue.
