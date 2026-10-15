---
name: hms-review
description: Review pending HMS changes against the project's quality gates before calling work done. Use after implementing an HMS change, or when the user asks to review the diff. Checks correctness, architecture fit, tenant isolation, security, performance, UX states, and regression risk — running the smallest verification that gives confidence.
argument-hint: [optional path or scope]
allowed-tools: Read, Grep, Glob, Bash(cd *), Bash(git status), Bash(git diff *), Bash(npm run *), Bash(npm test *), Bash(bash backend/scripts/verify-ci.sh*), Bash(bash webapp/scripts/verify-ci.sh*)
---

# HMS review

Review the current diff (or $ARGUMENTS if a scope is given). Start with `git diff` in the affected repo
to see what actually changed, then check only the gates that apply. Report findings most-important
first; if a gate doesn't apply, skip it silently.

## Gates

1. **Correctness** — does the change satisfy the requirement and handle the obvious edge cases?
2. **Architecture fit** — matches existing patterns? Thin controller / service logic;
   `controller`/`service`/`dto`/`module` layout; ESM `.js` imports. Frontend: thin `page.tsx` around a
   client component, reads via `useOrgQuery`, writes via a `saveX(api, form)` helper in `actions.ts`
   with `useOrgApi()`. No new abstraction or infra that isn't needed. No new roles, permissions,
   or RLS beyond the two admin roles of decision 0007 (V1 boundary). Flag what could be deleted: a
   reinvented standard-library or framework feature, an unneeded dependency, a speculative
   abstraction, an option nobody uses (where, what to cut, what replaces it).
3. **Tenant isolation** (the critical one — there is no RLS safety net):
   - Every new/changed backend Prisma query is **filtered by `organizationId`**.
   - No endpoint accepts `organization_id`/`created_by`/`updated_by` from the body.
   - Org pages live under `org/[slug]` so `OrgGate` resolves the org, and backend calls go through
     `useOrgApi`/`useOrgQuery`, which send the org **id** (not the slug) as `X-Org-Id`. The client is
     only selection: the backend `OrgAccessGuard` + org-filtered queries are the real enforcement.
4. **Type safety** — types correct and consistent; no stray `any` where a type exists; snake_case only on
   the wire, camelCase internally.
5. **Validation** — DTOs validate all external input; PATCH uses the partial pipe; unknown fields rejected.
6. **Security** — no PHI / Clerk tokens / secrets in logs or error messages; auth boundaries intact; no
   new committed secrets; input that reaches SQL goes through Prisma (no string-built queries). No
   response field the webapp doesn't read, PHI above all: lists and embeds (`*_data`) use their trimmed
   mapper, never the detail `toResponse()`, and no response carries audit ids, `updated_at`, the org id
   or a Clerk id.
7. **Performance** — no N+1 (use Prisma `include`/`select`); no redundant fetches; list endpoints keep
   pagination; frontend doesn't refetch unnecessarily.
8. **UX states** (frontend changes) — loading, error, empty, validation, and success paths handled;
   field errors still map from backend messages (names aligned).
9. **Regression** — could this affect existing behavior (shared form, shared service, changed API shape,
   changed validation message that the frontend parses)?

## Verify

Run the CI-mirroring script for each repo that changed: `bash backend/scripts/verify-ci.sh --no-e2e`
(drop `--no-e2e` if the change is backend-behavioral and local Postgres is up) and/or
`bash webapp/scripts/verify-ci.sh`. Don't use the webapp `lint` script to verify (it runs
`eslint --fix`). Report real results.

## Output

A short list of issues (with `file:line`) ranked by severity, then the verification results, then a
clear verdict: ready, or what must change first. Don't invent issues to pad the list.
