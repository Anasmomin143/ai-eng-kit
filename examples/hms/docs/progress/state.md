# Progress state

Snapshot of what's actually built vs. planned. Update this when a feature lands or scope shifts. Keep
it short — it's an index, not a changelog (git is the changelog).

_Last verified against code: 2026-09-27._

## Built (working in code)

| Area | Backend | Frontend |
|---|---|---|
| Auth (Clerk) | Global `ClerkAuthGuard`, `GET /me` provisioning | `@clerk/nextjs`, `proxy.ts`, sign-in/up pages |
| Organizations | `GET/POST /orgs`, `OrgAccessGuard` | `/home` lands in the last-visited (or first) org; switch/create orgs from the profile dropdown; `OrgGate` slug→id |
| Doctors | Full CRUD @ `hms/staff/doctors` + specializations + slots | list/create/edit/delete + form |
| Appointments | Full CRUD @ `hms/patient/appointments`, booking w/ advisory lock + partial unique index | list/book/edit/delete + dynamic slot picker |
| Specializations | Read-only, 25 seeded via migration | consumed by doctor form |
| **Patients** | Full CRUD @ `hms/patient/patients` + `search_patients`; city / identity type / insurance issuer are free-text columns (the option tables were dropped) | list/register/edit/delete + two-column form; sidebar links |
| **Outpatients + digital prescription** | Full CRUD @ `hms/patient/outpatients`; prescription (JSONB) + `next_visit` saved via the OP PATCH; `GET …/:id/prescription` renders an A4 PDF on demand with the saved prescription, or a blank pad (`src/reports/`, jsreport + Chrome) | OP list/register/modify/detail; **Configure Prescription** modal + Download from the detail page and the list ([features/outpatients.md](../features/outpatients.md)) |
| **Configurations** | `GET/PATCH /hms/organization/configuration` — the org's own profile on the `organizations` row (edit-only, no `:id`) | `org/[slug]/configuration` page reached from the profile dropdown (not the sidebar) |
| **CI** | GitHub Actions: `lint` / `build` / `test` / `coverage` workflows (e2e diff-coverage, report-only) | `lint` / `build` / `test` / `coverage` workflows (Vitest diff-coverage, report-only) |

## Roadmap (see `roadmap/`)

The roadmap was refreshed on 2026-09-27 to match the code. Its `README.md` is a status dashboard, and
`hms-v1/ROADMAP.md` + `hms-v1/TRACKING.md` hold the phases and the shipped log. Phases 1–3 are shipped;
next is **V1 completion** (the first three bullets below), then **V1 release** (hardening + deploy).
The original 3-week plan is archived at `roadmap/archive/hms-v1-original-plan/`.

## Not built yet (candidates / future scope)

- **Dashboard / stats** — no aggregation endpoints and no org home page (`/home` redirects into the
  org's Book Appointment page).
- **Appointment status changes** — `status` isn't in the appointment DTO, so only `ACTIVE` is ever
  written (the UI already has labels for Completed / Cancelled / No-show).
- **Staff access** — no invite/remove API or UI; an org is usable only by the user who created it.
- **Clinic hours enforcement** — `opens_at`/`closes_at`/`closed_weekdays` are stored but slot generation
  ignores them.
- **Webapp tests** — Vitest (jsdom + Testing Library) covers `lib/` helpers (utils, phone, honorific),
  the prescription labels, and the profile dropdown (Configurations link, org switcher). Forms and
  lists aren't covered yet, and there are no E2E tests.
  No `error.tsx` boundaries in HMS pages.
- **RLS, roles/permissions** — explicitly out of V1 (see
  [../decisions/0001-org-tenancy-not-hospital-no-rbac.md](../decisions/0001-org-tenancy-not-hospital-no-rbac.md)).
- **Deferred infra** (per roadmap/old notes): Docker, Redis/BullMQ, S3, OpenAI/pgvector, AWS deploy,
  Swagger, Helmet/rate-limiting (CORS is already enabled) — add only when a feature needs it.

## Known follow-ups (recorded, not yet done)

- Rotate the committed Clerk `sk_test_...` secret in both `.env` files; re-enable `.env` gitignore
  entries. (App-security task, not part of the AI-setup.)
- `backend/README.md` links a nonexistent `CLAUDE_AUTH_MULTI_TENANT_HMS.md`; `webapp/.env` comment says
  `X-Hospital-Id` (code uses `X-Org-Id`).
