# AGENTS.md — HMS ("AppZad")

Multi-tenant Hospital Management SaaS. This file is the small, stable entry point, read by every coding
agent (`CLAUDE.md` and `GEMINI.md` next to it only import it — edit here). Detail lives in
`docs/` — load it on demand via the `hms-context` skill; **do not read whole repos.**

## What this is

A hospital-side management app. Each **organization is a hospital**; staff manage doctors, patients,
and appointments within one org. V1 is a complete, usable product built incrementally.

## V1 boundary (do not cross without an explicit new-version decision)

- **Organization tenancy** via the `X-Org-Id` header + `OrganizationAccess` (ACTIVE-or-not).
- **Two org-scoped roles only** (`SUPER_ADMIN`, `ADMIN` on `OrganizationAccess`). They gate staff
  access (members/invitations) and org creation, nothing else: every member is an admin, and all other
  routes ask only ACTIVE-or-not. **No permission system. NO RLS**: isolation is application-level.
- The roles were added at the `OrganizationAccess` seam without re-architecting. Any further role,
  permission, or RLS is a new-version decision. See `docs/decisions/0001-org-tenancy-not-hospital-no-rbac.md`
  and `docs/decisions/0007-org-scoped-roles-staff-access.md`.
- Add infra (Docker, Redis/BullMQ, S3, OpenAI/pgvector, Swagger, rate-limiting) **only when a feature
  needs it** — not speculatively.

## Repositories (siblings under `HMS/`; not a monorepo)

| Path | What | Stack |
|---|---|---|
| `backend/` | REST API, prefix `/api/v1`, port 8080 | NestJS 12 · Prisma 7 · Postgres · **ESM** · **npm** · **Vitest** · **oxlint** |
| `webapp/` | Web app | Next.js 16 · React 19 · Tailwind v4 · Clerk · **pnpm** (`packageManager`) · **Vitest** (jsdom + Testing Library) |
| `roadmap/` | Plans (intent, not current architecture) | Markdown |
| `ai-engineering-kit/` | The reusable AI-engineering plugin; `examples/hms/` is the versioned copy of this root (`AGENTS.md` + its `CLAUDE.md`/`GEMINI.md` shims, `docs/`, `.claude/skills/`, `.agents/skills/` links) | Markdown · bash |

**Frontend product code lives ONLY in `webapp/app/(hms)/`, `webapp/components/hms/`, and `webapp/lib/`.**
Everything else in `webapp/` is untouched **Cruip Mosaic** template demo code — ignore it unless the
task is about the template.

## Auth & tenancy (both must be right)

- `Authorization: Bearer <clerk token>` — required on **every** backend route (global `ClerkAuthGuard`).
- `X-Org-Id: <org uuid>` — required on org-scoped controllers (`@UseGuards(OrgAccessGuard)`).
  - missing → 400 `organization_required` · no/removed access or unknown org → 403 (no leak) ·
    other org's record → 404.
- Identity is Clerk `user_id` (**never email**). The org is **server-derived** — never accept
  `organization_id`/`created_by`/`updated_by` from a request body.
- Frontend: slug = routing, **id = authorization**. Backend calls go from the browser: `useApi` gets the
  Clerk token per request (`getToken()`, never persisted by app code); each org is served at
  `{slug}.<root domain>`, `OrgGate` resolves the host's slug to an org the user can access, and
  `useOrgApi`/`useOrgQuery` send its **id** as `X-Org-Id`. The client only selects; the backend
  `OrgAccessGuard` decides.

## Key commands

```bash
# backend
cd backend && npm run start:dev          # :8080 (needs local Postgres + backend/.env)
npx prisma generate                      # after schema edits
npx prisma migrate deploy                # apply migrations
npx prisma migrate dev --name <change>   # new migration
npm run lint                             # oxlint
npm test                                 # unit (Vitest)
npm run test:e2e                         # e2e (needs local Postgres)

# webapp (pnpm; `corepack pnpm` if pnpm isn't on PATH)
cd webapp && pnpm dev                    # :5173 (needs webapp/.env)
pnpm exec eslint .                       # check-only (the `lint` script runs --fix)
pnpm test                                # unit + component (Vitest, jsdom)

# verify like CI does (run from each repo)
bash scripts/verify-ci.sh                # backend: add --no-e2e without local Postgres
```

## Engineering rules

1. **Inspect before modifying; reuse before creating; minimum context; smallest change that works.**
   Before writing code, stop at the first step that holds: does it need building at all → does it
   already exist in this codebase → does the standard library or platform do it → does an installed
   dependency do it → only then write the minimum code. Never trim validation, `organizationId`
   scoping, error handling, or the tests the testing rules below ask for. Mark a deliberate shortcut
   with a `// ponytail: <limit>; <upgrade path>` comment.
2. **Code is the source of truth.** When a doc disagrees with code, fix the doc and say so
   (hierarchy: code → schema/migrations → tests → READMEs → `docs/` → roadmap → archived notes).
3. Backend: **every service query filters by `organizationId`** (there is no RLS safety net). Thin
   controllers, logic in services. `controller`/`service`/`dto`/`module` per feature.
4. **ESM backend:** relative imports use `.js` extensions in `.ts` source.
5. **snake_case** on the API wire; no response envelope (lists are `{ count, results }`).
6. Validate all external input (global `ValidationPipe`, `whitelist` + `forbidNonWhitelisted`).
7. Never put PHI, Clerk tokens, or secrets in logs. Use fake data in dev.
8. No speculative features, premature abstractions, or silent architecture changes. If a request
   conflicts with tenant isolation or the V1 boundary, **stop and explain**.
9. **Git:** branch features off a fresh `origin/develop` and PR into `develop` (never `main`); open PRs
   ready for review, not as drafts; never merge or force-push unasked. **No AI attribution** in commit messages or PR descriptions (no `Co-Authored-By` trailer, no
   "Generated with" line).

## Testing expectations

- Tests **proportional to risk**, focused on security-sensitive behavior (tenant isolation,
  double-booking, validation). Backend uses Vitest; e2e mock the Clerk guard and set up a tenant via
  Prisma. Webapp uses Vitest (jsdom + Testing Library) for unit/component tests, plus one Playwright
  smoke spec of the main flow (`pnpm test:e2e`, local only: it needs the dev stack and a Clerk dev user;
  see `webapp/README.md`). CI runs lint, build,
  tests, and report-only diff coverage on every PR into `main` or `develop` in both repos.

## Context strategy (token efficiency — a hard requirement)

Start here → route with `hms-context` → read only the named files → expand only on boundary crossing.
Skip the Mosaic demo dirs and the `roadmap/` repo unless the task is about them. Never load an entire
repo, never re-summarize the whole project, never duplicate source into docs.

## Where knowledge lives (`docs/`)

- `architecture/overview.md` · `domain/model.md`
- `api/conventions.md` · `database/conventions.md` · `frontend/conventions.md`
- `features/*.md` — one per feature (e.g. `doctors.md`, `appointments.md`, `support.md`); list the dir
- `decisions/*` (why org-not-hospital, source-of-truth, archived stale doc)
- `progress/state.md` (built vs planned) · `development/workflow.md` (how the skills work)
- `operations/hosting-capacity.md` (production plans, capacity, monthly cost, go-live checklist)

## Definition of Done (for meaningful work)

- [ ] Requirement met, follows the existing architecture and conventions above.
- [ ] Tenant isolation intact (queries filtered by `organizationId`; no client `organization_id`;
      slug re-checked in actions).
- [ ] Types correct; relevant `lint`/build/tests run and pass (proportional to risk).
- [ ] No secrets/PHI in logs; input validated.
- [ ] Only the **affected** `docs/` updated (feature/decision/convention/progress). No source duplicated.
- [ ] Result reported plainly (what changed, what was verified, anything skipped).
