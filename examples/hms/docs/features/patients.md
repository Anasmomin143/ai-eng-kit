# Feature: Patients (+ city / identity-type / insurance-issuer options)

Register and manage patients in an organization. Three shared option lists (city, identity type,
insurance issuer) back the structured fields. Added in Phase 2 alongside the existing appointment flow.

## Behavior

- List with pagination (`page`, `page_size=15`), `search` (first/last name, phone, email), `sex` filter
  (comma-separated `MALE,FEMALE,NOT_TO_SAY`), `marital_status` filter (`yes`/`no`), and
  `date_from`/`date_to` (inclusive) date-range filters.
- Create / edit / delete. Delete is a **hard delete** and is **blocked (409) if the patient has
  appointments** (FK `Restrict`) — the UI surfaces this as `?error=has-appointments`.
- Phone number is unique **per organization** (`@@unique([organizationId, phoneNumber])`) → a 409 on
  create means a duplicate *within this org*. `age` is computed from `dob` (reuses `age()` from the
  doctors service), not stored.
- Gender uses the **shared** `Gender` enum (`MALE/FEMALE/NOT_TO_SAY`) — same as Doctor/Appointment
  (see [../decisions/0004-patient-module-lean-model.md](../decisions/0004-patient-module-lean-model.md)).
- Option lists (`patient-city`, `identity_type`, `insurance_issuer`) are org-independent GET/POST, like
  specializations. The patient references them by integer id (`city`, `identity_type`, `insurance_issuer`).

## Where the code is

**Backend** (`backend/src/patients/`):
- `patients.controller.ts` — `@UseGuards(OrgAccessGuard)` @ `hms/patient/patients`; plus three
  org-independent option controllers (`hms/patient/patient-city`, `.../identity_type`,
  `.../insurance_issuer`).
- `patients.service.ts` — org-scoped queries, `dbError()` mapping (P2002 phone→409, P2025→404,
  P2003→409), `checkOptions()` (referenced ids must exist), `toData`/`toResponse`, reuses `age()`.
- `patients.dto.ts` — `PatientDto` (name/gender/contact under `user`, matching doctors), `PatientListQuery`,
  `OptionDto`, partial `UpdatePatientDto` type.
- Migration `prisma/migrations/20260920221721_patient_module`.

**Frontend** (`webapp/app/(hms)/(shell)/org/[slug]/patients/`):
- `page.tsx` (list) · `new/page.tsx` (register) · `[id]/page.tsx` (edit) ·
  `patient-form.tsx` (two-column layout per the registration screenshot: left = basic/contact/personal/
  address, right = Health / Emergency / Identity / Insurance sections) · `actions.ts`
  (`savePatient`, `deletePatient`).
- `components/hms/sidebar.tsx` — Patient Management section gained **Patient Registration** + **Patients**.

## Gotchas

- **Patients are also written by the appointment flow** (`appointments.service.ts` upserts by phone). The
  new columns are all nullable and `address` was widened to nullable so booking keeps working unchanged.
- Payload is **HMS-flat** (name/gender/contact under `user`), NOT the Django spec's nested
  `user_post`/`address_post`/`health_insurance_post`. Response is `{ count, results }` / a doctors-style
  `toResponse`, not the Django `{count,next,previous}` / `user_data` shape.
- The registration screenshot shows an **Age** control; the API stores **dob** and returns computed
  `age`. FE sends `dob`; `age` is display-only.
- FE parses NestJS validation messages into per-field errors — keep input `name`s aligned with the DTO
  field names (409 is mapped to a `phone_number` message).
