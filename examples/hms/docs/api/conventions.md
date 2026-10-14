# API conventions (backend)

Read the actual controllers/DTOs for specifics; this is the shape everything follows.

## Shape

- **Base:** everything under global prefix **`/api/v1`** (set in `backend/src/main.ts`). Port **8080**.
- **JSON is snake_case** on the wire (`full_name`, `phone_number`, `created_at`, `time_slots`). DB/TS is
  camelCase; each service hand-writes `toData()` / `toResponse()` translators. Keep this — do not leak
  camelCase to clients.
- **No response envelope.** Handlers return raw objects/values. There is no `{ success, data }` wrapper.
  - List endpoints return **`{ count, results: [...] }`**.
  - `GET /me` and `PATCH /me` → `{ id, email, name, phone_number, createdAt }` (`createdAt` is a legacy
    camelCase key, kept so the shape doesn't break). `PATCH /me` takes only `name` and `phone_number`
    (E.164) and updates the caller's own row, found from the token. `GET /orgs` → `[{ id, name, slug, created_at }]`.
- **No Swagger.** The API is documented in `backend/README.md` (accurate) — update that table when you
  add/change an endpoint.
- **Days are India time** (UTC+05:30) for every org: "today" and any `YYYY-MM-DD` filter on a timestamp
  go through `src/common/day.ts` (`today()`, `dayRange()`); date-only columns are compared as dates.
  See [../decisions/0005-hospital-day-is-india-time.md](../decisions/0005-hospital-day-is-india-time.md).

## Auth & tenancy headers

- `Authorization: Bearer <clerk token>` — **required on every route** (global guard).
- `X-Org-Id: <organization uuid>` — required on org-scoped controllers (`@UseGuards(OrgAccessGuard)`).
  - Missing/empty → **400 `organization_required`**
  - Unknown org, or no/removed ACTIVE access → **403** (identical either way; never leaks existence)
  - Record belongs to another org → **404** (filtered out by the service query)
- **Never accept `organization_id` / `created_by` / `updated_by` from the body** — the pipe rejects
  unknown fields (400), and the server sets these from `req.org.id` / `req.auth`.
- A new user's first request creates their user row from Clerk. If Clerk fails → **503
  `user_sync_unavailable`**: nothing is created, and the next request retries.

## DTOs & validation

- `class-validator` + `class-transformer`, one `*.dto.ts` per module. Enums imported from the generated
  Prisma client (`../generated/prisma/enums.js`).
- Custom regexes: date `YYYY-MM-DD`; time slot `([01]\d|2[0-3]):[0-5][05]:00` (5-minute steps).
- Every list caps `page_size` at 100 (`@Max(100)`).
- An image sent as a data URL (report logo / letterhead, doctor signature) is checked in the service
  with `checkImage` (`src/common/image.ts`): real PNG/JPEG bytes only, because the PDF renderer loads
  it. The file itself is stored in R2, never in the database; the row keeps its key
  ([file storage](../operations/file-storage.md)).
- **PATCH is partial:** the update type is a plain TS `type` (the global pipe ignores it); the controller
  applies a **local partial pipe** built from the create DTO with `skipUndefinedProperties: true`, so
  only the fields actually sent are validated. Pattern: `partialDoctorPipe`, `partialAppointmentPipe`.

## Errors

- Thrown as Nest built-ins: `BadRequestException` 400, `UnauthorizedException` 401,
  `ForbiddenException` 403, `NotFoundException` 404, `ConflictException` 409. The one global filter,
  `SafeExceptionFilter`, turns any **non-HTTP** error into a plain 500 and logs it as class, code and
  stack only, because a Prisma error message can carry patient data.
- **429** comes only from `@UserThrottle(n)` (`src/common/user-throttle.ts`): `n` calls a minute per
  signed-in user, on the routes that send an email or render a PDF (invite, resend, prescription PDF,
  layout preview). Nothing else is rate-limited. See
  [../decisions/0006-rate-limit-email-and-pdf-routes.md](../decisions/0006-rate-limit-email-and-pdf-routes.md).
- Prisma error codes are mapped in per-service `dbError()` helpers: **P2002 → 409** (unique;
  target is inspected to tell phone-conflict from slot-conflict), **P2025 → 404**, **P2003 → 409**
  (FK, e.g. "doctor has appointments").
- **A message a user can see is a plain sentence** with no field, column or API names in it. An error
  about one input is sent as `message: { <field>: "Sentence." }`, which the webapp shows under that
  input: throw `fieldError` (400) or `fieldConflict` (409) from `src/common/field-conflict.ts`, and
  never build the text from the field name. Validation errors get the same shape from the
  `exceptionFactory` in `src/common/validation.ts`, which every pipe shares: one message per field (the
  check written first in the DTO), keyed by the field's own name, the last segment of its path
  (`user.first_name` → `first_name`), with the property name taken out and the first letter
  capitalised ("Must be shorter than or equal to 50 characters"). So a DTO's custom `message` can be a
  plain sentence. A plain-string `message` is for an error that belongs to no input (e.g. `Past
  appointments cannot be modified`); see [../frontend/conventions.md](../frontend/conventions.md).

## Endpoint map (current)

Public (no token): `GET /health`.
Org-independent: `GET|PATCH /me`, `GET /orgs`, `POST /orgs` (`SUPER_ADMIN` somewhere), `GET /hms/specializations`.
Org-scoped (need `X-Org-Id`):
- `GET|POST /hms/staff/doctors`, `GET|PATCH|DELETE /hms/staff/doctors/:id`,
  `GET /hms/staff/doctors/:id/slots/:date`
- `GET|POST /hms/patient/appointments`, `GET|PATCH|DELETE /hms/patient/appointments/:id`
- `GET|POST /hms/patient/patients`, `GET /hms/patient/patients/search_patients`,
  `GET|PATCH|DELETE /hms/patient/patients/:id`
- `GET|POST /hms/patient/outpatients`, `GET|PATCH|DELETE /hms/patient/outpatients/:id`,
  `GET /hms/patient/outpatients/:id/prescription` (PDF)
- `GET|PUT /hms/organization/report-layouts/:type`, `POST …/:type/preview` (only `op_prescription`)
- `GET|PATCH /hms/organization/configuration` (the org's own profile; edit-only, no `:id`/POST)
- `GET /hms/dashboard?days=1|7|30|90` or `?date_from=&date_to=` (≤ 90 days ending by today) (the period's analytics vs
  the period before, + today's appointments; read-only)
- `POST /hms/support/tickets` (`multipart/form-data`; write-only, no GET; see `../features/support.md`)
- `GET /hms/organization/members`, `DELETE …/members/:userId`, `GET|POST /hms/organization/invitations`,
  `POST …/invitations/:id/resend`, `DELETE …/invitations/:id` (also behind `OrgAdminGuard`)

Full descriptions live in `backend/README.md`.
