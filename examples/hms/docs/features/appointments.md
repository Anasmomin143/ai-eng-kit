# Feature: Appointments

Book and manage patient appointments with a doctor in a given slot. An appointment keeps the patient
details it was booked with; it never creates or edits a patient record (see [patients.md](patients.md)).

## Behavior

- List with pagination (`page`, `page_size=15`), `search` (matches patient name/phone, doctor name, or
  token number), `upcoming_appointments` (from today, India time), comma-separated `status`, and
  `date_from`/`date_to` filters.
- The **dashboard** lists today's appointments by slot, **read-only** (status badge, no actions), and
  charts the period's appointments by status and slot ([dashboard.md](dashboard.md)).
- **Booking rules** (a new appointment):
  - A slot whose start (`appointment_date` + `time_slot`, India time) is at or before now is rejected
    with **400** `Appointment date and time cannot be in the past`, keyed `{ appointment_date }` for a
    past day or `{ time_slot }` for an earlier slot today. The slots endpoint never offers one (a past
    date returns `[]`).
  - A later slot today, or any offered slot on a later day up to the **booking window**, is accepted.
    The window is the organization's *Maximum Booking Window* (Settings → Administration,
    `max_booking_days`, default 90): the last bookable day is today (India time) + N, the whole of
    it. A later date is **400** `{ appointment_date: "Appointments can be booked up to N days ahead." }`,
    and the slots endpoint returns `[]` for it.
- **Modifying rules** (an existing appointment):
  - **Past** means dated before today (India time). A past appointment only changes its `status`
    (the badge menu, unchanged); any other change is **400** `Past appointments cannot be modified`.
    Deleting it still works.
  - One dated **today** stays editable, even after its slot has started.
  - Moving one (doctor, date or slot) needs it `ACTIVE`, else **400** with a sentence per moved field
    (`{ time_slot: "The time slot can only be changed while the appointment is scheduled." }`), and a
    slot that has not started, as when booking.
  - A **changed date** must be inside the booking window, as when booking. Lowering the window
    never touches existing appointments: one already beyond it opens and saves normally while its
    date is kept (its own slot stays selectable, although the slots endpoint offers none that day).
  - The edit form resends every field, so a value equal to the stored one is not a change.
- **Book (POST):** two steps in the UI, with no step indicator. **1. Search patient**
  (`patients/search_patients`, debounced): pick a registered patient, or *Continue without patient*
  for a direct appointment. **2. Appointment** form, the same one edit uses: prefilled from the picked
  patient's full record (`patients/:id`) and still editable, with no selected-patient banner; *Back*
  returns to step 1. The backend validates the doctor exists in the
  org, the slot is one the doctor offers and has not started, and links **the picked `patient`**
  (must be in this org, else **404** `{ patient: "Patient not found" }`) or, without one, **a
  registered patient only if exactly one patient in the org has that phone** (otherwise `patient_id`
  stays null). It assigns a server-side `token_number` and creates the appointment with
  `status = ACTIVE`. Booking is **concurrency-safe**: a transaction takes a
  `pg_advisory_xact_lock` for token sequencing and relies on the **partial unique index**
  (`WHERE status='ACTIVE'`) as the final guard → **409** ("This appointment slot is no longer
  available.") if the slot is already taken.
- **Edit (PATCH):** partial, under the modifying rules above; re-checks availability when
  doctor/date/slot changes (409 on conflict). PATCH never takes `patient`.
  Only a **changed** phone number re-runs the patient link — the edit form resends the phone every
  time, so an unchanged one keeps the link (including one made by registering from the appointment).
  In the UI, *Modify* is left out of the row and detail menus for a past appointment, and its edit URL
  shows "This appointment's date has passed, so it can no longer be modified." with a link back. A
  completed, cancelled or no-show one shows its doctor, date and slot read-only ("Only a scheduled
  appointment can be moved."). An error that belongs to no input shows in a red banner above the form.
- **Response:** `patient` holds the booked details (incl. `honorific`) plus the link — `patient.id` and
  `patient.patient_id` (`P-000012`) of the registered patient, or `null` for both.
- **Register patient:** an unlinked appointment offers *Register patient* in the detail page's Actions
  menu (the list tags those rows *Not registered*). It opens `patients/new?appointment=<id>`
  prefilled from the appointment; saving creates the patient and links **only that appointment**, even
  if others share the phone (see [patients.md](patients.md)). A linked one offers *View patient*.
- **Delete:** hard delete (204).
- **Status:** `ACTIVE`, `COMPLETED`, `CANCELLED`, `NO_SHOW` (UI: Scheduled / Completed / Cancelled /
  No-show, `webapp/lib/appointment-status.ts`). Booking always writes `ACTIVE` (POST rejects `status`);
  PATCH `{ status }` changes it. Only `ACTIVE` holds the slot, so any other status frees it for a new
  booking; making one `ACTIVE` again hits the partial index → **409** if the slot was retaken.
- **Changing the status** (list and detail page): click the status badge to pick any status (the •••
  menus no longer change it). Cancelling asks first. Reactivating into a slot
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
  `saved.tsx`) · `appointment-form.tsx` (client form: hidden picked `patient` + dynamic slot picker; the
  date picker disables days before today and after today + the org's `max_booking_days`, India time; `isPast()` decides whether *Modify* is offered) ·
  `actions.ts` (`saveAppointment`, `setAppointmentStatus`, `deleteAppointment`, `getSlots`).
  The Register / View patient menu item is in `detail.tsx`.
  `status.tsx` holds the status change shared by list and detail: `useStatusChange()` (confirm,
  busy, 409 banner) and `StatusMenu` (the clickable badge). Each status's label, colors and icon
  live in one table, `webapp/lib/appointment-status.ts`.
- `getSlots` is a plain client helper (not a Server Action) called as doctor+date change; renders
  available slots as selectable buttons (submit disabled until a slot is chosen).

## Gotchas

- The slot-conflict guarantee is the **SQL-only partial unique index** — not visible in
  `schema.prisma` (see [../database/conventions.md](../database/conventions.md)).
- The frontend maps **409 → `time_slot` conflict** and a plain-string **404 → unknown `doctor`** into
  field errors; field-keyed messages (`{ patient }`, `{ appointment_date }`, `{ time_slot }`,
  `{ doctor }`) pass straight through, and a plain-string 400 (the past-appointment one) lands in the
  form's banner. Keep those meanings stable.
- Phones may be shared by several patients, so a phone links a patient only when it is unambiguous;
  booking never modifies the patient record.
