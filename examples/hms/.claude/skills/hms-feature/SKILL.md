---
name: hms-feature
description: Build or change an HMS feature end-to-end (e.g. "book appointment cancellation", "add a doctor fee filter"). Use when the user asks to implement, add, or modify HMS functionality. Runs the full workflow — route context, inspect existing code, plan, implement across backend and/or webapp following the project's conventions, verify, review, and update only affected docs.
argument-hint: <feature request>
allowed-tools: Read, Grep, Glob, Edit, Write, Bash(cd *), Bash(npm run *), Bash(npm test *), Bash(npx prisma *), Bash(pnpm *), Bash(corepack pnpm *), Bash(bash backend/scripts/verify-ci.sh*), Bash(bash webapp/scripts/verify-ci.sh*), Bash(git status), Bash(git diff *), Bash(git log *), Bash(gh issue view *), Bash(bash .claude/skills/hms-ticket/status.sh*), Bash(bash .claude/skills/hms-sync/sync.sh*), Bash(bash .claude/skills/hms-dev/dev.sh preflight*), Bash(graphify update .)
---

# HMS feature workflow

Request: **$ARGUMENTS**

Follow these steps in order. **Skip steps that don't apply** (a frontend-only change does no DB work).
Keep the change minimal and aligned with existing patterns — reuse before creating.

**Start from current code** (new work only). Run `bash .claude/skills/hms-sync/sync.sh` and act on
its output as `hms-sync` says. It pulls every repo and the kit, copies new `AGENTS.md` and skills into
the HMS root, never touches a repo with uncommitted work, and asks about conflicts. Skip it when this
work continues a branch that already has an open PR (review fixes, a bug in that PR), because it
would switch that repo to `main`. If it copied a new `AGENTS.md` or skills, re-read `AGENTS.md`;
changed skills apply from the next session. When the work needs the app, the database or tests, also
run `bash .claude/skills/hms-dev/dev.sh preflight` (dependencies, lockfile, Prisma client,
migrations). If `graphify-out/graph.json` exists, refresh it with `graphify update .` (code only).

0. **Picked an issue?** When the request names one (`#53`, `backend#53`, or a URL; a bare `#53` is
   `appzad-org/backend`), read it (`gh issue view <n> --repo appzad-org/<repo>`): it is the
   requirement, and its *Acceptance criteria* are the definition of done. Then mark it picked up:
   `bash .claude/skills/hms-ticket/status.sh "In progress" <ref>`. Keep the ref for `hms-ship`
   (*In review*, and a comment ticking the issue's checkboxes the work meets) and `hms-announce` (*Ready to test*). A `needs: gh auth refresh -s project` line
   doesn't block the work; tell the user once.

1. **Route context.** Use `hms-context` to classify the request and load only the relevant files/docs.
   Do not read whole repos or the Mosaic/roadmap dirs.

2. **Understand the requirement.** Restate it in one line. If it conflicts with the V1 boundary
   (no roles beyond decision 0007's two admin roles, no permissions, no RLS) or tenant isolation,
   **stop and explain** instead of implementing.

3. **Inspect existing implementation.** Read the actual code for the touched feature (from step 1).
   Confirm current behavior from code, not docs. Note the conventions you must match
   (snake_case wire, ESM `.js` imports, org-scoped queries, client forms via `useOrgApi`, etc.).

4. **Roadmap check (cheap).** Is this in `roadmap/hms-v1/` or `docs/progress/state.md`? Note dependencies
   or conflicts. If it changes a roadmap assumption, plan to record that in `docs/progress/state.md`
   (don't rewrite the roadmap).

5. **Impact & plan.** Name which repos/files change (endpoint? page? action? schema/migration?). Write a
   short plan. For anything non-trivial or multi-file, confirm the plan with the user before editing.

6. **Implement.** Make the changes, matching conventions:
   - Backend: thin controller + service logic; **every query filtered by `organizationId`**; DTO
     validation; snake_case `toResponse()` for the detail and `toListResponse()` for a list (only the
     columns its screen reads: check the webapp's reads before adding a field); no response carries
     `created_by`/`updated_by`/`updated_at`, the org id or a Clerk id; ESM `.js` imports; map Prisma
     errors in `dbError()`.
     Schema change → `npx prisma migrate dev --name <change>` + `npx prisma generate`.
   - Frontend: `page.tsx` is a thin wrapper around a client component. Read with
     `useOrgQuery(path)`; write with a plain `saveX(api, form)` helper in the feature's `actions.ts`,
     called with `useOrgApi()` (it parses Nest messages into per-field errors). Submit via `onSubmit`,
     keep errors/saving in `useState`. Pages under `org/[slug]` get the org from `OrgGate`, which sends
     the org **id** (never the slug) as `X-Org-Id`. Keep input `name`s equal to the DTO field names.
     Edit only under `app/(hms)`, `components/hms`, `lib/`.
   - **UI change** (new/changed page, component, layout, or styling): design it deliberately, inside
     the existing look (Tailwind v4 tokens, `utility-patterns.css`, `docs/frontend/conventions.md`);
     no new fonts or palettes, no restyle of existing screens. Skip for logic-only changes.
     - *Plan first:* note the page's one job, its audience (hospital staff), and a short layout sketch;
       reuse existing components and tokens before adding any.
     - *Hierarchy:* one element is the focus; keep the rest quiet. Line length under ~80 characters.
       Skip the generic tells: all-caps labels, an eyebrow above every heading, one word accented in
       a heading, identical cards with one radius and shadow everywhere, gradient decoration, `→` on
       every link, numbered markers on content that isn't a sequence. Borders, dividers and labels
       must carry information, not decorate.
     - *Motion:* only what answers a user action (open, expand, confirm); no entrance animations on
       every section, no hover effects on every card. Respect reduced motion.
     - *Quality floor:* works down to phone width, visible keyboard focus, sufficient contrast, and
       real loading, empty and error states (an empty screen invites the next action).
     - *Words:* plain user language, sentence case, active voice. Buttons say what happens ("Save
       changes", not "Submit"), and the same action keeps one name through the flow (button, toast).
       Errors say what went wrong and how to fix it, never vaguely and never apologising.

7. **Tests — proportional to risk.** Add/extend `backend/test/<feature>.e2e-spec.ts` for
   security-sensitive or booking/validation logic (mirror existing specs: mock the Clerk guard, set up a
   tenant via Prisma, send `X-Org-Id`). Don't pad low-risk changes with tests. Webapp: Vitest with
   jsdom + Testing Library (`*.test.ts(x)` next to the code; mock Clerk/router as in
   `components/hms/profile-dropdown.test.tsx`) for logic worth covering.

8. **Verify** with the scripts that mirror CI (pnpm, check-only eslint, `next typegen` before `tsc`):
   `bash backend/scripts/verify-ci.sh --no-e2e` (drop `--no-e2e` when the change is backend-behavioral
   and local Postgres is up) and `bash webapp/scripts/verify-ci.sh`. Never use the webapp `lint` script
   for verification; it runs `eslint --fix` and rewrites files. Report actual results; if something
   fails or was skipped, say so.

9. **Review.** Apply `hms-review`'s quality gates (tenant isolation, security, regression, UX states).

10. **Update only affected docs.** Feature behavior → `docs/features/*`; new architecture choice →
    a new `docs/decisions/*`; convention change → the matching `docs/*/conventions.md`; newly-built →
    `docs/progress/state.md`. Smallest edit; no source duplication.

11. **Report.** What changed (files), what was verified (with results), what was skipped and why, and any
    doc updated. Update `backend/README.md`'s endpoint table if you added/changed an endpoint. Then offer
    `/hms-ship` to branch, commit, and open the PRs.

See `docs/development/workflow.md` for the rationale.
