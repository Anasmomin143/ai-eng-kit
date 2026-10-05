# Feature: Appointments

Book and manage patient appointments with a doctor in a given slot. An appointment keeps the patient
details it was booked with; it never creates or edits a patient record (see [patients.md](patients.md)).

## Behavior

- List with pagination (`page`, `page_size=15`), `search` (matches patient name/phone, doctor name, or
  token number), `upcoming_appointments` (from today, India time), comma-separated `status`, and
  `date_from`/`date_to` filters.
- The **dashboard** lists today's appointments by slot, **read-only** (status badge, no actions), and
  charts the period's appointments by status and slot ([dashboard.md](dashboard.md)).
- **No past slots:** a slot whose start (`appointment_date` + `time_slot`, India time) is at or
  before now is rejected with **400** `Appointment date and time cannot be in the past`, keyed
  `{ appointment_date }` for a past day or `{ time_slot }` for an earlier slot today. The slots
  endpoint never offers one (a past date returns `[]`).
- **Book (POST):** two steps in the UI. **1. Search patient** (`patients/search_patients`, debounced):
  pick a registered patient, or *Continue without patient* for a direct appointment. **2. Appointment**
  form, prefilled from the picked patient's full record (`patients/:id`) and still editable; a chip
  shows who was picked, with *Change* back to step 1. The backend validates the doctor exists in the
  org, the slot is one the doctor offers and has not started, and links **the picked `patient`**
  (must be in this org, else **404** `{ patient: "Patient not found" }`) or, without one, **a
  registered patient only if exactly one patient in the org has that phone** (otherwise `patient_id`
  stays null). It assigns a server-side `token_number` and creates the appointment with
  `status = ACTIVE`. Booking is **concurrency-safe**: a transaction takes a
  `pg_advisory_xact_lock` for token sequencing and relies on the **partial unique index**
  (`WHERE status='ACTIVE'`) as the final guard → **409** ("This appointment slot is no longer
  available.") if the slot is already taken.
- **Edit (PATCH):** partial; re-checks availability when doctor/date/slot changes (409 on conflict).
  Only an `ACTIVE` appointment can change doctor/date/slot (400 per changed field otherwise), and only
  to a slot that has not started; unchanged values, which the edit form always resends, are fine, so
  patient details of a past appointment stay editable. PATCH never takes `patient`.
  Only a **changed** phone number re-runs the patient link — the edit form resends the phone every
  time, so an unchanged one keeps the link (including one made by registering from the appointment).
- **Response:** `patient` holds the booked details (incl. `honorific`) plus the link — `patient.id` and
  `patient.patient_id` (`P-000012`) of the registered patient, or `null` for both.
- **Register patient:** an unlinked appointment offers *Register patient* in the ••• menu (list and
  detail page; the list tags those rows *Not registered*). It opens `patients/new?appointment=<id>`
  prefilled from the appointment; saving creates the patient and links **only that appointment**, even
  if others share the phone (see [patients.md](patients.md)). A linked one offers *View patient*.
- **Delete:** hard delete (204).
- **Status:** `ACTIVE`, `COMPLETED`, `CANCELLED`, `NO_SHOW` (UI: Scheduled / Completed / Cancelled /
  No-show, `webapp/lib/appointment-status.ts`). Booking always writes `ACTIVE` (POST rejects `status`);
  PATCH `{ status }` changes it. Only `ACTIVE` holds the slot, so any other status frees it for a new
  booking; making one `ACTIVE` again hits the partial index → **409** if the slot was retaken.
- **Changing the status** (list and detail page): click the status badge to pick any status, or use
  the ••• menu, which offers every status but the current one (*Reactivate*, *Mark completed*, *Mark
  no-show*, *Cancel appointment*, each with its icon). Cancelling asks first. Reactivating into a slot
  that was booked again shows a red banner naming it (409). The list has a Status filter.

## Where the code is

**Backend** (`backend/src/appointments/`):
- `appointments.controller.ts` — `@UseGuards(OrgAccessGuard)` @ `hms/patient/appointments`.
- The same file also declares the slots controller — `@ hms/staff/doctors/:id/slots/:date`.
- `appointments.service.ts` — booking transaction + advisory lock, `registeredPatientId()` (phone →
  patient link), `dbError()`.
- `appointments.dto.ts` — `AppointmentDto`, `AppointmentListQuery`.

**Frontend** (`webapp/app/(hms)/(shell)/org/[slug]/appointments/`):
- `page.tsx` + `appointments-list.tsx` (list) · `new/page.tsx` (book: `NewAppointment` holds the
  step, `patient-step.tsx` is step 1) · `[id]/page.tsx` + `detail.tsx`
  (read-only detail) · `[id]/edit/page.tsx` (edit) · `[id]/created`, `[id]/updated` (success panels via
  `saved.tsx`) · `appointment-form.tsx` (client form: picked-patient chip + dynamic slot picker; the
  date picker disables days before today, India time) ·
  `actions.ts` (`saveAppointment`, `setAppointmentStatus`, `deleteAppointment`, `getSlots`).
  `patientAction()` (in `appointment-form.tsx`) is the shared Register / View patient menu item;
  `status.tsx` holds the status change shared by list and detail: `useStatusChange()` (confirm,
  busy, 409 banner), `StatusMenu` (the clickable badge) and `statusActions()` (the ••• items). Each
  status's label, colors, icon and action wording live in one table, `webapp/lib/appointment-status.ts`.
- `getSlots` is a plain client helper (not a Server Action) called as doctor+date change; renders
  available slots as selectable buttons (submit disabled until a slot is chosen).

## Gotchas

- The slot-conflict guarantee is the **SQL-only partial unique index** — not visible in
  `schema.prisma` (see [../database/conventions.md](../database/conventions.md)).
- The frontend maps **409 → `time_slot` conflict** and a plain-string **404 → unknown `doctor`** into
  field errors; field-keyed messages (`{ patient }`, `{ appointment_date }`, `{ time_slot }`) pass
  straight through. Keep those meanings stable.
- Phones may be shared by several patients, so a phone links a patient only when it is unambiguous;
  booking never modifies the patient record.
