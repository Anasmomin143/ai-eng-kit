# Feature: Configurations (organization profile)

The current organization's basic profile — organization info, contact, location. Phase 2 keeps this
deliberately small: it is **not** a generic settings system, and only the fields the API supports.

## Behavior

- **Edit-only.** An organization is the tenant and always already exists (creating one is what grants
  access), so there is no create step: `GET` the profile, `PATCH` changes. No `:id` in the path — the
  organization comes from `X-Org-Id` (like every org-scoped route).
- Fields live as **columns on the `organizations` row** (migration `..._organization_configuration`):
  `name` (required), plus nullable `head_name`, `license`, `business_identification_number`, `website`,
  `helpline_number`, `helpline_email`, `city`, `state`, `pincode`.
- **Clinic hours** (migration `..._add_organization_hours`, backend#15 · webapp#12): `opens_at` /
  `closes_at` (`HH:MM:SS`) and `closed_weekdays` (unique `Weekday` values). **Informational only** —
  doctor slot generation still uses only the doctor's own `time_slots`.
- **Partial PATCH:** only the fields sent are written (a local partial pipe, like doctors/appointments),
  so an untouched field is never cleared. Validation: `website` is a URL, `helpline_email` an email,
  `helpline_number` a phone — all only when present. Backend validation is the source of truth.
- Reached from the **Settings** sidebar's *Configurations* (`/settings/configuration`; the old
  `/configuration` redirects).
- **Appointment Settings** (migration `..._organization_appointment_settings`, backend#73): two
  `NOT NULL` integer columns on the same row and the same `GET|PATCH`, edited on their own page,
  **Settings → Administration** (`/settings/administration`), not on Configurations:
  `max_booking_days` (default 90; enforced by appointments, see [appointments.md](appointments.md))
  and `op_validity_days` (default 7; copied onto each new OP, see [outpatients.md](outpatients.md)).
  Whole numbers from 1 to 365, `null` refused. Any active member can change them, like the profile.

## Where the code is

**Backend** (`backend/src/organization/`): `organization.controller.ts` (`@UseGuards(OrgAccessGuard)` @
`hms/organization`, `GET|PATCH configuration`, no `:id`), `organization.service.ts` (`get`/`update` by
`req.org.id`; hand-written snake_case `toResponse()`/`toData()`), `organization.dto.ts`,
`organization.module.ts`. Registered in `app.module.ts`.

**Frontend** (`webapp/app/(hms)/(shell)/org/[slug]/configuration/`): `page.tsx`, `configuration-form.tsx`
(client; `useOrgQuery` to load, `saveConfiguration` to PATCH, inline success/field errors),
`actions.ts`; that `page.tsx` only redirects, and `settings/configuration/page.tsx` renders the form. The
link is in `webapp/components/hms/sidebar.tsx` (`settingsSections`). Administration is
`settings/administration/` (`appointment-settings.tsx` + `actions.ts`'s `saveAppointmentSettings`, which
PATCHes only the two settings).

**Tests:** `backend/test/organization-config.e2e-spec.ts` — read/update, partial PATCH, validation, and
tenant isolation (another org can't see or edit this org's profile), including the Appointment Settings'
defaults and range. Their effect is tested in `appointments.e2e-spec.ts` (booking window) and
`outpatients.e2e-spec.ts` (validity).
