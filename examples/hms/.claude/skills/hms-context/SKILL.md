---
name: hms-context
description: Route an HMS task to the minimum context it needs before reading code. Use at the start of any HMS work — building or changing a feature, fixing a bug, reviewing, or answering "how does X work" — to decide which few files and docs to load instead of scanning the repos. Classifies the request (UI, frontend, backend, API, database, auth/tenancy, testing, security, cross-cutting) and names only the relevant files.
allowed-tools: Read, Grep, Glob, Bash(git status), Bash(git log *), Bash(graphify query *)
---

# HMS context router

Goal: load the **minimum** context for the task, then stop. Never read a whole repo. Skip the Cruip
Mosaic demo dirs and the `roadmap/` repo unless the task is explicitly about them.

## Step 1 — classify the request

Pick the primary class (a task may add one neighbor when it truly crosses a boundary):

- **UI / frontend** — a page, form, list, layout, styling, client interaction.
- **Backend / API** — an endpoint, controller, service, DTO, validation, error/status behavior.
- **Database** — schema, migration, Prisma query, constraint, seed.
- **Auth / tenancy** — sign-in, org selection, `X-Org-Id`, access checks, isolation.
- **Testing** — adding/adjusting tests or verifying behavior.
- **Security** — isolation, secrets, PHI, injection, validation review.
- **Cross-cutting / feature** — needs both an endpoint and a page (most `/feature` requests).

## Step 2 — load only this

**Always:** `AGENTS.md` (already small; usually in context already).

| Class | Also load (docs) | Then read (code — only the specific files) |
|---|---|---|
| UI / frontend | `docs/frontend/conventions.md` + the relevant `docs/features/*.md` | the specific `webapp/app/(hms)/**` page/form/`actions.ts`; `webapp/lib/api.ts` + `webapp/lib/org.tsx` if it calls the backend |
| Backend / API | `docs/api/conventions.md` (+ `docs/domain/model.md` if data-shaped) | the specific `backend/src/<module>/*.ts` (controller/service/dto) |
| Database | `docs/database/conventions.md` + `docs/domain/model.md` | `backend/prisma/schema.prisma`; the relevant `backend/prisma/migrations/*`; the service that queries it |
| Auth / tenancy | `docs/architecture/overview.md` + `docs/decisions/0001-*.md` | `backend/src/auth/clerk-auth.guard.ts`, `backend/src/orgs/org-access.guard.ts`; `webapp/proxy.ts`, `webapp/components/hms/org-gate.tsx`, `webapp/lib/org.tsx` |
| Testing | `docs/api/conventions.md` + the feature doc | `backend/test/<feature>.e2e-spec.ts` (mirror its pattern) |
| Security | `docs/decisions/0001-*.md` + `docs/api/conventions.md` | only the code paths in scope |
| Cross-cutting / feature | the matching `docs/features/*.md` + both `api` and `frontend` conventions | the endpoint files **and** the page/action files for that feature |

Find the feature doc by listing `docs/features/` and picking by topic (e.g. booking →
`appointments.md`, org profile → `configurations.md`). Don't rely on a remembered list; features are
added often. No doc for the topic → read the code directly.

**Code graph, if you have one.** When the table doesn't name the files you need, or the question is
about connections ("what calls this", "what breaks if this changes"), and `graphify-out/graph.json`
exists at the HMS root with the `graphify` CLI installed, ask it first:
`graphify query "<what you need>"`. Then read only the few files it points to that the task needs. No
graph → targeted search. Don't build one yourself; setup is in `docs/development/workflow.md`.

## Step 3 — expand only on a real boundary crossing

Add the neighboring class **only when the task needs it** (e.g. a new UI needs a new endpoint → add the
Backend row). A frontend-only visual change does **no** database or backend reading. A backend-only fix
does **no** frontend reading.

## Hard exclusions (unless the task is explicitly about them)

- `webapp/app/(default|alternative|auth|onboarding|double-sidebar|pay)/**`, most of `webapp/components/**`
  (keep `components/hms/**`), all of `webapp/data/**` — **Cruip Mosaic demo code, not the product.**
- `roadmap/**` — product intent only; not current architecture.
- `ai-engineering-kit/**` — the reusable kit (and a versioned copy of this setup); not product code.
- `docs/decisions/archive/**` — stale, historical; never load as guidance.

## Output

State the class and the exact short list of files you will read — then read them. If unsure between two
classes, name the narrower one and expand only if the code proves you need more.
