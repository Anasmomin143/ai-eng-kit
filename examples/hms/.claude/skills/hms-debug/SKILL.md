---
name: hms-debug
description: Diagnose and fix an HMS bug by root cause. Use when the user reports an HMS problem — an error, a wrong status code, a failing request, a page that misbehaves (e.g. "appointment API returns 500", "doctor list is empty", "form shows the wrong error"). Classifies the symptom to the likely layer, reproduces, inspects the specific code path, fixes minimally, and verifies.
argument-hint: <problem description>
allowed-tools: Read, Grep, Glob, Edit, Bash(cd *), Bash(npm run *), Bash(npm test *), Bash(npx prisma *), Bash(curl *), Bash(git log *), Bash(git diff *), Bash(bash backend/scripts/verify-ci.sh*), Bash(bash webapp/scripts/verify-ci.sh*), Bash(gh issue view *), Bash(bash .claude/skills/hms-ticket/status.sh*), Bash(bash .claude/skills/hms-sync/sync.sh*), Bash(bash .claude/skills/hms-dev/dev.sh preflight*), Bash(graphify update .)
---

# HMS debug

Problem: **$ARGUMENTS**

Work from symptom → cause → minimal fix. Don't guess-edit; confirm the cause in code first.

**Start from current code** (new work only). Run `bash .claude/skills/hms-sync/sync.sh` and act on
its output as `hms-sync` says. It pulls every repo and the kit, copies new `AGENTS.md` and skills into
the HMS root, never touches a repo with uncommitted work, and asks about conflicts. Skip it when the
bug is in a branch that already has an open PR, because it would switch that repo to `main`. If it
copied a new `AGENTS.md` or skills, re-read `AGENTS.md`; changed skills apply from the next session.
When reproducing needs the app, the database or tests, also run
`bash .claude/skills/hms-dev/dev.sh preflight` (dependencies, lockfile, Prisma client, migrations).
If `graphify-out/graph.json` exists, refresh it with `graphify update .` (code only).

**From an issue?** When the problem names one (`#53`, `backend#53`, or a URL; a bare `#53` is
`appzad-org/backend`), read it with `gh issue view` and mark it picked up:
`bash .claude/skills/hms-ticket/status.sh "In progress" <ref>`. Keep the ref: `hms-ship` posts the
root cause and fix on it and moves it to *In review*.

## Step 1 — classify the symptom (HMS-specific signatures)

| Symptom | Likely cause | Look at |
|---|---|---|
| **400 `organization_required`** | `X-Org-Id` header missing | the frontend call: org routes must use `useOrgApi`/`useOrgQuery` (`lib/org.tsx`), not plain `useApi`/`useQuery` (`lib/api.ts`) |
| **403** on an org route | user has no/removed ACTIVE access, or unknown org | `org-access.guard.ts`; `organization_access` row; is the right org **id** (not slug) sent? |
| **404** on a record that exists | it belongs to another org (query filtered it out) | the service query's `organizationId` filter; which org is selected |
| **401** everywhere | Clerk token missing/invalid/pending | `clerk-auth.guard.ts`; `CLERK_SECRET_KEY` / `CLERK_AUTHORIZED_PARTIES`; token attach in `lib/api.ts` |
| **409** on booking | slot already ACTIVE (partial unique index) or duplicate phone/reg | `appointments.service.ts` (advisory lock + index); `dbError()` target inspection |
| **Form shows wrong/blank field error** | backend message shape ≠ frontend parser expectation | the `saveX` helper's parser in the feature's `actions.ts` vs. the DTO field names/messages |
| **500** | unhandled service error / Prisma issue / bad env | backend logs; the service method; `RDB_*` env; `npx prisma generate` run? |
| **Empty list** | over-filtered query, wrong org, or pagination | the list service query + the path/query params the page passes to `useOrgQuery` |

## Step 2 — route context

Use `hms-context` to load only the files for that layer. Read the **actual** code path end to end
(controller → service → Prisma, or page → client component → `actions.ts` helper → `useOrgApi`).

## Step 3 — reproduce

Confirm the failure: a targeted `curl` to `http://localhost:8080/api/v1/...` with the right headers, a
failing test, or the exact UI step. State the expected vs. actual.

## Step 4 — fix minimally

Change the smallest thing that fixes the root cause. Preserve conventions (org-scoped query, ESM `.js`
imports, snake_case, client forms via `useOrgApi`). Don't refactor unrelated code. If the root cause is a design
conflict with tenant isolation or the V1 boundary, stop and explain.

## Step 5 — verify

Re-run the reproduction; then run `bash backend/scripts/verify-ci.sh` (add `--no-e2e` if no local
Postgres) and/or `bash webapp/scripts/verify-ci.sh` for the repos you touched.
Add a regression test if the bug was in security-sensitive or booking/validation logic.

## Step 6 — report

**Root cause** and **Fix**, 1–2 lines each (root cause with `file:line`): `hms-ship` posts exactly
these two on the issue. Then how you verified it, and whether a doc needs a one-line update (e.g. a
newly-discovered gotcha → the relevant `docs/*/conventions.md`). Offer `/hms-ship` to open the PR.
