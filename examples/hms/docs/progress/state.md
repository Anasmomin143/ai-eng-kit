# Progress state

Snapshot of what's actually built vs. planned. Update this when a feature lands or scope shifts. Keep
it short — it's an index, not a changelog (git is the changelog).

_Last verified against code: 2026-10-05._

## Built (working in code)

| Area | Backend | Frontend |
|---|---|---|
| Auth (Clerk) | Global `ClerkAuthGuard`, `GET /me` provisioning (a Clerk failure on a new user's first request → 503 `user_sync_unavailable`); `PATCH /me` edits your own name and mobile number | `@clerk/nextjs`, `proxy.ts`, sign-in/up pages; `app/(hms)/error.tsx` error card (and `app/global-error.tsx` for the root layouts); in-frame `not-found` / `error` pages inside an org. **Settings area** with its own sidebar (My Account, Users & Access, Reports, Configurations, Administration, Support) at `org/[slug]/settings/*` + `support`; the old `/account`, `/staff`, `/reports`, `/configuration` URLs redirect. **My Account** edits name + mobile; the profile dropdown (My Account, Settings, Sign out) shows the saved name |
| Organizations | `GET/POST /orgs` (`GET` carries the user's `role`; `POST` only for a `SUPER_ADMIN` somewhere; slugs 3–60 chars, reserved hostnames rejected), `OrgAccessGuard`; `*.` org-subdomain origins for CORS + the token's `azp` | **each org at its own hostname** `{slug}.<root>` (`proxy.ts` rewrites to `org/[slug]`, `www.` → bare 308, old `/org/...` URLs 404; [frontend conventions](../frontend/conventions.md)); `/home` lands on the first org's Dashboard, or **No Organization Access** (lists only the user's own orgs) with none; switch orgs from the profile dropdown, *Create organization* only while in an org where you're `SUPER_ADMIN`; `OrgGate` slug→id |
| **Staff access** | Members + invitations @ `hms/organization/{members,invitations}` behind `OrgAdminGuard`; org-scoped `SUPER_ADMIN`/`ADMIN` roles ([decision 0007](../decisions/0007-org-scoped-roles-staff-access.md)); invites resolved through Clerk, activated on first sign-in | Settings > **Users & Access** (`org/[slug]/settings/users`): members, pending invitations, invite modal, remove/resend/revoke ([features/staff-access.md](../features/staff-access.md)) |
| Doctors | Full CRUD @ `hms/staff/doctors` + specializations + slots (5-minute steps) | list/create/edit/delete + form with a slot generator (10/15/30/60 min; warns about slots outside opening hours) |
| Appointments | Full CRUD @ `hms/patient/appointments`, booking w/ advisory lock + partial unique index; responses carry the linked patient (`patient.id`/`patient_id` or `null`); POST takes an optional picked `patient`; past slots rejected and never offered (India time); PATCH sets `status`, list filters by it; an appointment dated before today changes only its `status` | list/book/edit/delete + dynamic slot picker; booking starts with a **patient search** step (or a direct appointment); row menu View / Modify / Delete (no Modify once the date has passed; its edit URL shows a notice); **Register patient** / **View patient** on the detail page; status changes from the badge picker; status filter ([features/appointments.md](../features/appointments.md)) |
| Specializations | Read-only, 25 seeded via migration | consumed by doctor form |
| **Patients** | Full CRUD @ `hms/patient/patients` + `search_patients`; city / identity type / insurance issuer are free-text columns (the option tables were dropped); `POST` with `appointment` registers from it and links it | list/register/edit/delete + two-column form (prefilled from `?appointment=`; warns on the same name + mobile); sidebar links; **OPD history** dialog from the detail page's Actions menu ([features/patients.md](../features/patients.md)) |
| **Outpatients + digital prescription** | Full CRUD @ `hms/patient/outpatients` (list filters include `patient`, for the OPD history); prescription (JSONB) + `next_visit` saved via the OP PATCH; `GET …/:id/prescription` renders an A4 PDF on demand with the saved prescription, or a blank pad (`src/reports/`, jsreport + Chrome) | OP list/register/modify/detail; **Configure Prescription** modal from the detail page; Download from the detail page and the list ([features/outpatients.md](../features/outpatients.md)) |
| **Report header** | `GET/PUT /hms/organization/report-layouts/op_prescription` + `POST …/preview`: the org's OP prescription header layout (logo and letterhead images stored in R2, backend#107) | Settings > Reports (`org/[slug]/settings/reports`) |
| **Dashboard** | `GET /hms/dashboard?days=1\|7\|30\|90` or a custom `?date_from=&date_to=` (≤ 90 days, ending by today): the period's totals vs the period before, daily trends, breakdowns (status, payment mode, visit mode), the top 5 doctors, today's appointments | the org's home (`org/[slug]/dashboard`; sidebar's first item, logo, `/home`): read-only analytics that fit the viewport on desktop (no page scroll from 1280 px), one period dropdown (presets + range calendar), tiles with % change and sparklines, four cards (visits per day, today's appointments, top 5 doctors, status & payments), one empty state for an empty period; numbers and legend chips link to their filtered lists ([features/dashboard.md](../features/dashboard.md)) |
| **Configurations** | `GET/PATCH /hms/organization/configuration` — the org's own profile on the `organizations` row (edit-only, no `:id`) | Settings > Configurations (`org/[slug]/settings/configuration`) |
| **Appointment Settings** | `max_booking_days` (default 90) / `op_validity_days` (default 7) on the same row and endpoint; enforced on booking, date changes and slots, and copied onto each new OP (backend#73) | Settings > Administration (`org/[slug]/settings/administration`); the appointment date picker stops at today + the window |
| **Support** | `POST /hms/support/tickets` (multipart; write-only, no GET): subject, description, one optional PNG/JPEG/PDF ≤ 2 MB stored in R2 (the row keeps its key); AppZad reads tickets in the database (backend#50) | Settings sidebar > **Support** (`org/[slug]/support`): the form with client-side type/size checks, then a "Ticket submitted" panel ([features/support.md](../features/support.md)) |
| **CI** | GitHub Actions: `lint` / `build` / `test` / `coverage` workflows (e2e diff-coverage, report-only) on PRs into and pushes to `main` and `develop` | `lint` / `build` / `test` / `coverage` workflows (Vitest diff-coverage, report-only), same branches; `deploy` stays on `main` only |
| **Deployment** | `Dockerfile` (Chrome libs for jsreport), public `GET /health`, optional `RDB_SSLMODE` (Neon); global `SafeExceptionFilter` keeps PHI out of unhandled-error logs; production runbook + first-org SQL bootstrap in `backend/README.md` (Railway + Neon + Clerk; why: [0008](../decisions/0008-hosting.md)) | Vercel production deploy on every push to `main` (`.github/workflows/deploy.yml`, Vercel CLI); production variables documented in `.env.example`; `pnpm-lock.yaml` is the only lockfile; `.env.production` ignored |

Days are India time everywhere ("today", created-date filters, OP numbers):
[../decisions/0005-hospital-day-is-india-time.md](../decisions/0005-hospital-day-is-india-time.md).

Errors a user can see are plain sentences sent as `message: { <field>: "Sentence." }`, validation
errors included (`backend/src/common/validation.ts`); see [../api/conventions.md](../api/conventions.md).

## Roadmap (see `roadmap/`)

The roadmap was refreshed on 2026-10-12 to match the code. Its `README.md` is a status dashboard,
`hms-v1/ROADMAP.md` + `hms-v1/TRACKING.md` hold the phases, the shipped log and the follow-ups, and
`go-to-market/PLAN.md` holds the demo & marketing plan. All of the V1 build order (steps 1–6), the deployment
(step 7, except the Clerk key rotation and broader webapp tests) and the website (step 8, `appzad.com`,
website#2–#8) have shipped, plus the work outside the build order that the roadmap now lists (org hostnames,
onboarding, support tickets, Settings, PAT IDs, Appointment Settings and more).

**Next is go-to-market, not a feature:** launch blockers (paid Vercel, Railway and Neon plans — see
[../operations/hosting-capacity.md](../operations/hosting-capacity.md) — uptime monitor, key
rotation, release-gate run, legal review, pricing), then a demo organization on production filled through
the public API, then a field launch in Nanded aimed at small hospitals. Product candidates from that research
(ABDM, WhatsApp messages, IPD, a Marathi interface) each need a new-version decision. The original 3-week plan
is archived at `roadmap/archive/hms-v1-original-plan/`.

## Not built yet (candidates / future scope)

- **Clinic hours enforcement** — `opens_at`/`closes_at`/`closed_weekdays` are stored. The doctor form
  only warns about slots outside opening hours; the backend's booking availability ignores all three.
- **Webapp tests** — Vitest (jsdom + Testing Library) covers `lib/` helpers (utils, phone, honorific),
  the prescription labels, the profile dropdown (Configurations link, org switcher, the
  *Create organization* gate), the appointment status actions, the patient OPD history, the dashboard,
  the security headers (`next.config.test.ts`), the slot generator (`lib/slots`), org hostnames
  (`lib/org-host`), No Organization Access, the duplicate-patient check, the Support form and `lib/api`'s
  headers. Forms, lists and the
  Users & Access page aren't covered yet. E2E is one Playwright smoke spec of the main flow
  (`webapp/e2e/smoke.spec.ts`, `pnpm test:e2e`, local only, not in CI).
- **RLS, more roles, permissions** — out of V1. The only roles are the two org-scoped admin roles of
  [../decisions/0007-org-scoped-roles-staff-access.md](../decisions/0007-org-scoped-roles-staff-access.md)
  (amending [0001](../decisions/0001-org-tenancy-not-hospital-no-rbac.md)); anything more is a new
  decision.
- **File storage (backend#107):** report images, doctor signatures and support attachments live in a
  private Cloudflare R2 bucket and the rows keep only their keys (`backend/src/storage/`, runbook
  [../operations/file-storage.md](../operations/file-storage.md)). The existing files were moved in
  production on 2026-10-14; deploy 2 drops the old columns, then a `VACUUM FULL` frees their space.
- **Deferred infra** (per roadmap/old notes): Redis/BullMQ, OpenAI/pgvector, Swagger. Add these
  only when a feature needs one. The backend now has a `Dockerfile` for deployment. CORS is enabled;
  rate limiting exists only on the four
  email/PDF routes (in-memory, see
  [../decisions/0006-rate-limit-email-and-pdf-routes.md](../decisions/0006-rate-limit-email-and-pdf-routes.md));
  the webapp sends basic security headers (anti-framing, nosniff, Referrer-Policy, HSTS) but no script CSP;
  the backend sends helmet's defaults.

## Known follow-ups (recorded, not yet done)

- Rotate the Clerk `sk_test_...` secret that was committed in both repos (owner, Clerk dashboard). The
  `.env` files are untracked and gitignored as of the 2026-09-30 security audit fixes (backend#33),
  but the old key is still in git history until it is rotated.
- **Stranded stack: PAT patient IDs and age-or-DOB registration never reached `main`.** backend#56 /
  webapp#38 merged into `feature/no-org-access-signup-fix` after it had already merged (backend#55,
  webapp#37), and backend#57 / webapp#39 merged on top of them (`feature/patient-code-timestamp-id`).
  New patients still get `P-000001`. They need new PRs against `develop`; `/hms-sync` lists them.
- **Two docs trees.** `appzad-org/docs` on GitHub started from a 2026-09-29 copy of this `docs/` and has
  moved on separately. Its decision numbers differ (its 0004 is org roles, its 0005 is PAT IDs) and it
  has an open org-hostname decision (docs#1). Pick one source and merge the other into it.
- Rate-limit counters are in memory: they reset on restart and are correct only for a single backend
  instance ([0006](../decisions/0006-rate-limit-email-and-pdf-routes.md)).
- **Production gaps** ([0008](../decisions/0008-hosting.md)): nobody is alerted when the live site goes
  down; the webapp is on Vercel Hobby, which is for non-commercial use. The 2026-10-14 hosting check
  ([../operations/hosting-capacity.md](../operations/hosting-capacity.md)) found Vercel Pro, Railway Pro and
  Neon Launch are needed before real data (about $50–60/month at 10–25 hospitals), with a go-live checklist.
- **Backups (backend#52):** a nightly encrypted `pg_dump` to Cloudflare R2 with 7-day retention
  (`backend/.github/workflows/backup.yml`, runbook [../database/backup.md](../database/backup.md)) is
  live on `main` since 2026-10-14 (first run 38480425454); a production test restore matched Neon's row
  counts the same day. Neon Free's 6-hour point-in-time restore covers the most recent hours.
- The V1 release gate (production run-through + tenant-isolation checks, `roadmap/hms-v1/ROADMAP.md`)
  is a manual check on the live site and hasn't been recorded as run.
