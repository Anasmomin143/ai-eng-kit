# Progress state

Snapshot of what's actually built vs. planned. Update this when a feature lands or scope shifts. Keep
it short — it's an index, not a changelog (git is the changelog).

_Last verified against code: 2026-09-21._

## Built (working in code)

| Area | Backend | Frontend |
|---|---|---|
| Auth (Clerk) | Global `ClerkAuthGuard`, `GET /me` provisioning | `@clerk/nextjs`, `proxy.ts`, sign-in/up pages |
| Organizations | `GET/POST /orgs`, `OrgAccessGuard` | `select-org` (list/create), slug→id resolution |
| Doctors | Full CRUD @ `hms/staff/doctors` + specializations + slots | list/create/edit/delete + form |
| Appointments | Full CRUD @ `hms/patient/appointments`, booking w/ advisory lock + partial unique index | list/book/edit/delete + dynamic slot picker |
| Specializations | Read-only, 25 seeded via migration | consumed by doctor form |

## Roadmap phases (see `roadmap/hms-v1/`)

Product intent is captured in the roadmap. Current work corresponds roughly to its **Phase 2**
(doctors, appointments). Note the roadmap predates the org pivot and assumes a monorepo + `hospitalId`
+ more standalone modules — treat it as *intent*, not current architecture
(see [../decisions/0002-source-of-truth-and-stale-claude-md.md](../decisions/0002-source-of-truth-and-stale-claude-md.md)).

## Not built yet (candidates / future scope)

- **Standalone Patients module** — patients exist only via appointment booking (upsert by phone). No
  patient list/detail/search endpoints or pages.
- **Dashboard / stats** — no aggregation endpoints; org `home` page is a stub (welcome + one card).
- **Appointment status transitions UI** beyond edit (confirm/complete/cancel/no-show as first-class actions).
- **Webapp tests** — no test framework installed; no `loading.tsx`/`error.tsx` boundaries in HMS pages.
- **RLS, roles/permissions** — explicitly out of V1 (see
  [../decisions/0001-org-tenancy-not-hospital-no-rbac.md](../decisions/0001-org-tenancy-not-hospital-no-rbac.md)).
- **Deferred infra** (per roadmap/old notes): Docker, Redis/BullMQ, S3, OpenAI/pgvector, AWS deploy,
  Swagger, CORS/Helmet/rate-limiting — add only when a feature needs it.

## Known follow-ups (recorded, not yet done)

- Rotate the committed Clerk `sk_test_...` secret in both `.env` files; re-enable `.env` gitignore
  entries. (App-security task, not part of the AI-setup.)
- `backend/README.md` links a nonexistent `CLAUDE_AUTH_MULTI_TENANT_HMS.md`; `webapp/.env` comment says
  `X-Hospital-Id` (code uses `X-Org-Id`).
