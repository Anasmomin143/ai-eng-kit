# Progress state

Snapshot of what's actually built vs. planned. Update this when a feature lands or scope shifts. Keep
it short — it's an index, not a changelog (git is the changelog).

_Last verified against code: 2026-09-29._

## Built (working in code)

| Area | Backend | Frontend |
|---|---|---|
| Auth (Clerk) | Global `ClerkAuthGuard`, `GET /me` provisioning | `@clerk/nextjs`, `proxy.ts`, sign-in/up pages |
| Organizations | `GET/POST /orgs`, `OrgAccessGuard` | `/home` lands on the last-visited (or first) org's Dashboard; switch/create orgs from the profile dropdown; `OrgGate` slug→id |
| Doctors | Full CRUD @ `hms/staff/doctors` + specializations + slots | list/create/edit/delete + form |
| Appointments | Full CRUD @ `hms/patient/appointments`, booking w/ advisory lock + partial unique index; responses carry the linked patient (`patient.id`/`patient_id` or `null`); PATCH sets `status`, list filters by it | list/book/edit/delete + dynamic slot picker; **Register patient** / **View patient** and the status badge picker + ••• status actions (complete / no-show / cancel / reactivate); status filter ([features/appointments.md](../features/appointments.md)) |
| Specializations | Read-only, 25 seeded via migration | consumed by doctor form |
| **Patients** | Full CRUD @ `hms/patient/patients` + `search_patients`; city / identity type / insurance issuer are free-text columns (the option tables were dropped); `POST` with `appointment` registers from it and links it | list/register/edit/delete + two-column form (prefilled from `?appointment=`); sidebar links; **OPD history** on the detail page ([features/patients.md](../features/patients.md)) |
| **Outpatients + digital prescription** | Full CRUD @ `hms/patient/outpatients` (list filters include `patient`, for the OPD history); prescription (JSONB) + `next_visit` saved via the OP PATCH; `GET …/:id/prescription` renders an A4 PDF on demand with the saved prescription, or a blank pad (`src/reports/`, jsreport + Chrome) | OP list/register/modify/detail; **Configure Prescription** modal + Download from the detail page and the list ([features/outpatients.md](../features/outpatients.md)) |
| **Report header** | `GET/PUT /hms/organization/report-layouts/op_prescription` + `POST …/preview`: the org's OP prescription header layout | Settings > Reports page (`org/[slug]/reports`) |
| **Dashboard** | `GET /hms/dashboard?days=1\|7\|30\|90`: the period's totals vs the period before, daily trends, breakdowns (status, slot, payment mode, visit mode), top doctors, patients seen, today's appointments | the org's home (`org/[slug]/dashboard`; sidebar's first item, logo, `/home`): read-only analytics with a period picker, tiles with % change, Chart.js charts, today's appointments; numbers and legend chips link to their filtered lists ([features/dashboard.md](../features/dashboard.md)) |
| **Configurations** | `GET/PATCH /hms/organization/configuration` — the org's own profile on the `organizations` row (edit-only, no `:id`) | `org/[slug]/configuration` page reached from the profile dropdown (not the sidebar) |
| **CI** | GitHub Actions: `lint` / `build` / `test` / `coverage` workflows (e2e diff-coverage, report-only) | `lint` / `build` / `test` / `coverage` workflows (Vitest diff-coverage, report-only) |

Days are India time everywhere ("today", created-date filters, OP numbers):
[../decisions/0005-hospital-day-is-india-time.md](../decisions/0005-hospital-day-is-india-time.md).

## Roadmap (see `roadmap/`)

The roadmap was refreshed on 2026-09-27 to match the code. Its `README.md` is a status dashboard, and
`hms-v1/ROADMAP.md` + `hms-v1/TRACKING.md` hold the phases and the shipped log. Phases 1–3 are shipped.
On 2026-09-28 the rest of V1 was fixed as a build order: 1 patient registration from an appointment →
2 appointment status → 3 patient OPD history → 4 report header → 5 dashboard → 6 staff access →
7 deployment; 8 the website comes after V1. The original 3-week plan is archived at
`roadmap/archive/hms-v1-original-plan/`.

## Not built yet (candidates / future scope)

- **Staff access** — no invite/remove API or UI; an org is usable only by the user who created it.
- **Clinic hours enforcement** — `opens_at`/`closes_at`/`closed_weekdays` are stored but slot generation
  ignores them.
- **Webapp tests** — Vitest (jsdom + Testing Library) covers `lib/` helpers (utils, phone, honorific),
  the prescription labels, the profile dropdown (Configurations link, org switcher), the appointment
  status actions, the patient OPD history, and the dashboard. Forms and
  lists aren't covered yet, and there are no E2E tests.
  The dashboard is the only HMS page with an `error.tsx` boundary.
- **RLS, roles/permissions** — explicitly out of V1 (see
  [../decisions/0001-org-tenancy-not-hospital-no-rbac.md](../decisions/0001-org-tenancy-not-hospital-no-rbac.md)).
- **Deferred infra** (per roadmap/old notes): Docker, Redis/BullMQ, S3, OpenAI/pgvector, AWS deploy,
  Swagger — add only when a feature needs it. CORS is enabled; rate limiting exists only on the four
  email/PDF routes (in-memory, see
  [../decisions/0006-rate-limit-email-and-pdf-routes.md](../decisions/0006-rate-limit-email-and-pdf-routes.md));
  the webapp sends basic security headers but no script CSP.

## Known follow-ups (recorded, not yet done)

- Rotate the Clerk `sk_test_...` secret that was committed in both repos (owner, Clerk dashboard). The
  `.env` files are untracked and gitignored as of the 2026-09-30 security audit fixes (backend#33),
  but the old key is still in git history until it is rotated.
- `backend/README.md` links a nonexistent `CLAUDE_AUTH_MULTI_TENANT_HMS.md`; `webapp/.env` comment says
  `X-Hospital-Id` (code uses `X-Org-Id`).
