# Progress state

Snapshot of what's actually built vs. planned. Update this when a feature lands or scope shifts. Keep
it short — it's an index, not a changelog (git is the changelog).

_Last verified against code: 2026-09-25._

## Built (working in code)

| Area | Backend | Frontend |
|---|---|---|
| Auth (Clerk) | Global `ClerkAuthGuard`, `GET /me` provisioning | `@clerk/nextjs`, `proxy.ts`, sign-in/up pages |
| Organizations | `GET/POST /orgs`, `OrgAccessGuard` | `/home` lands in the last-visited (or first) org; switch/create orgs from the profile dropdown; `OrgGate` slug→id |
| Doctors | Full CRUD @ `hms/staff/doctors` + specializations + slots | list/create/edit/delete + form |
| Appointments | Full CRUD @ `hms/patient/appointments`, booking w/ advisory lock + partial unique index | list/book/edit/delete + dynamic slot picker |
| Specializations | Read-only, 25 seeded via migration | consumed by doctor form |
| **Patients** | Full CRUD @ `hms/patient/patients` + city/identity-type/insurance-issuer option APIs (Phase 2) | list/register/edit/delete + two-column form; sidebar links |
| **Outpatients + prescription PDF** | Full CRUD @ `hms/patient/outpatients`; `GET …/:id/prescription` renders an A4 PDF on demand (`src/reports/`, jsreport + Chrome) | OP list/register/modify; "download prescription" from the list |
| **Configurations** | `GET/PATCH /hms/organization/configuration` — the org's own profile on the `organizations` row (edit-only, no `:id`) | `org/[slug]/configuration` page reached from the profile dropdown (not the sidebar) |
| **CI** | GitHub Actions: `lint` / `build` / `test` / `coverage` workflows (e2e diff-coverage, report-only) | `lint` / `build` / `test` / `coverage` workflows (Vitest diff-coverage, report-only) |

## Roadmap phases (see `roadmap/hms-v1/`)

Product intent is captured in the roadmap. Current work corresponds roughly to its **Phase 2**
(doctors, appointments). Note the roadmap predates the org pivot and assumes a monorepo + `hospitalId`
+ more standalone modules — treat it as *intent*, not current architecture
(see [../decisions/0002-source-of-truth-and-stale-claude-md.md](../decisions/0002-source-of-truth-and-stale-claude-md.md)).

## Not built yet (candidates / future scope)

- **Dashboard / stats** — no aggregation endpoints; org `home` page is a stub (welcome + one card).
- **Appointment status transitions UI** beyond edit (confirm/complete/cancel/no-show as first-class actions).
- **Webapp tests** — Vitest (jsdom + Testing Library) covers `lib/utils` and the profile dropdown
  (Configurations link, org switcher). Forms and lists aren't covered yet, and there are no E2E tests.
  No `error.tsx` boundaries in HMS pages.
- **RLS, roles/permissions** — explicitly out of V1 (see
  [../decisions/0001-org-tenancy-not-hospital-no-rbac.md](../decisions/0001-org-tenancy-not-hospital-no-rbac.md)).
- **Deferred infra** (per roadmap/old notes): Docker, Redis/BullMQ, S3, OpenAI/pgvector, AWS deploy,
  Swagger, CORS/Helmet/rate-limiting — add only when a feature needs it.

## Known follow-ups (recorded, not yet done)

- Rotate the committed Clerk `sk_test_...` secret in both `.env` files; re-enable `.env` gitignore
  entries. (App-security task, not part of the AI-setup.)
- `backend/README.md` links a nonexistent `CLAUDE_AUTH_MULTI_TENANT_HMS.md`; `webapp/.env` comment says
  `X-Hospital-Id` (code uses `X-Org-Id`).
