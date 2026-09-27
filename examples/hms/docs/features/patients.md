# Feature: Patients

Register and manage patients in an organization. Each patient gets an org-scoped **patient ID**
(`P-000001`). Added in Phase 2 (backend#7 · webapp#5).

## Behavior

- List with pagination (`page`, `page_size=15`), `search` (first/last name, phone, email, or patient ID —
  `P-000012`, `p12` and `12` all find patient 12), `gender` filter (comma-separated
  `MALE,FEMALE,NOT_TO_SAY`), `marital_status` filter (`yes`/`no`), and `date_from`/`date_to` (inclusive)
  date-range filters.
- `GET …/patients/search_patients?query=` — patient picker for the booking and OP forms: the first 10
  list matches, contact fields only.
- Create / edit / delete. Delete is a **hard delete** and is **blocked (409) if the patient has
  appointments or OP visits** (FK `Restrict`) — the UI surfaces this as `?error=has-appointments`.
- **Patient ID** comes from `organizations.patient_counter`, incremented in the create transaction, so a
  number is never reused. Unique per org (`@@unique([organizationId, patientNumber])`).
- **Phone numbers are not unique** — several patients (e.g. a family) may share one (indexed, not
  unique). Phones are stored as E.164 (backend#14).
- `age` is computed from `dob` (reuses `age()` from the doctors service), not stored.
- Gender uses the **shared** `Gender` enum (`MALE/FEMALE/NOT_TO_SAY`) — same as Doctor/Appointment
  (see [../decisions/0004-patient-module-lean-model.md](../decisions/0004-patient-module-lean-model.md)).
- `city`, `identity_type`, `insurance_issuer` are **free-text** columns (the shared option tables were
  dropped in `20260921130000_patient_text_options`). `guardian_relation` is a stored prefix
  (`S/o`, `InL/o`, …) shown before the guardian's name.

## Where the code is

**Backend** (`backend/src/patients/`):
- `patients.controller.ts` — `@UseGuards(OrgAccessGuard)` @ `hms/patient/patients` (list,
  `search_patients`, get, create, patch, delete).
- `patients.service.ts` — org-scoped queries, patient-ID search, counter-based numbering, `dbError()`
  (P2025→404, P2003→409), `toData`/`toResponse`.
- `patients.dto.ts` — `PatientDto` (name/gender/contact under `user`, matching doctors),
  `PatientListQuery`, partial `UpdatePatientDto` type.
- Migrations `…_patient_module`, `…_patient_text_options`, `…_patient_id_shared_phone`,
  `…_guardian_relation`.

**Frontend** (`webapp/app/(hms)/(shell)/org/[slug]/patients/`):
- `page.tsx` + `patients-list.tsx` (list) · `new/page.tsx` (register) · `[id]/page.tsx` + `detail.tsx`
  (read-only detail) · `[id]/edit/page.tsx` (edit) · `[id]/created`, `[id]/updated` (success panels via
  `saved.tsx`) · `patient-form.tsx` (two-column form: basic/contact/personal/address on the left,
  Health / Emergency / Identity / Insurance on the right) · `actions.ts` (`savePatient`, `deletePatient`).

## Gotchas

- **Booking never creates or edits a patient.** An appointment keeps its own patient details and links
  to a registered patient only when exactly one patient in the org has that phone
  (see [appointments.md](appointments.md)).
- Payload is **HMS-flat** (name/gender/contact under `user`), NOT the Django spec's nested
  `user_post`/`address_post`/`health_insurance_post`. Response is `{ count, results }` / a doctors-style
  `toResponse`, not the Django `{count,next,previous}` / `user_data` shape.
- The registration screen shows an **Age** control; the API stores **dob** and returns computed
  `age`. FE sends `dob`; `age` is display-only.
- FE parses NestJS validation messages into per-field errors — keep input `name`s aligned with the DTO
  field names.
