# Feature: Appointments

Book and manage patient appointments with a doctor in a given slot. An appointment keeps the patient
details it was booked with; it never creates or edits a patient record (see [patients.md](patients.md)).

## Behavior

- List with pagination (`page`, `page_size=15`), `search` (matches patient name/phone, doctor name, or
  token number), `upcoming_appointments`, and `date_from`/`date_to` filters.
- **Book (POST):** validates the doctor exists in the org and the slot is one the doctor offers,
  **links a registered patient only if exactly one patient in the org has that phone** (otherwise
  `patient_id` stays null), assigns a server-side `token_number`, and creates the appointment with
  `status = ACTIVE`. The booking form's patient picker uses `patients/search_patients`. Booking is **concurrency-safe**: a transaction takes a
  `pg_advisory_xact_lock` for token sequencing and relies on the **partial unique index**
  (`WHERE status='ACTIVE'`) as the final guard → **409** ("This appointment slot is no longer
  available.") if the slot is already taken.
- **Edit (PATCH):** partial; re-checks availability when doctor/date/slot changes (409 on conflict). A
  changed phone number re-runs the patient link.
- **Delete:** hard delete (204).
- Statuses: `ACTIVE`, `COMPLETED`, `CANCELLED`, `NO_SHOW` (UI: Scheduled / Completed / Cancelled /
  No-show, `webapp/lib/appointment-status.ts`). **`status` is not in the DTO yet**, so only `ACTIVE` is
  ever written — status actions are the next roadmap item.

## Where the code is

**Backend** (`backend/src/appointments/`):
- `appointments.controller.ts` — `@UseGuards(OrgAccessGuard)` @ `hms/patient/appointments`.
- The same file also declares the slots controller — `@ hms/staff/doctors/:id/slots/:date`.
- `appointments.service.ts` — booking transaction + advisory lock, `registeredPatientId()` (phone →
  patient link), `dbError()`.
- `appointments.dto.ts` — `AppointmentDto`, `AppointmentListQuery`.

**Frontend** (`webapp/app/(hms)/(shell)/org/[slug]/appointments/`):
- `page.tsx` + `appointments-list.tsx` (list) · `new/page.tsx` (book) · `[id]/page.tsx` + `detail.tsx`
  (read-only detail) · `[id]/edit/page.tsx` (edit) · `[id]/created`, `[id]/updated` (success panels via
  `saved.tsx`) · `appointment-form.tsx` (client form: patient picker + dynamic slot picker) ·
  `actions.ts` (`saveAppointment`, `deleteAppointment`, `getSlots`).
- `getSlots` is a **server action called from the client** as doctor+date change; renders available
  slots as selectable buttons (submit disabled until a slot is chosen).

## Gotchas

- The slot-conflict guarantee is the **SQL-only partial unique index** — not visible in
  `schema.prisma` (see [../database/conventions.md](../database/conventions.md)).
- The frontend maps **409 → `time_slot` conflict** and **404 → unknown `doctor`** into field errors; keep
  those status meanings stable.
- Phones may be shared by several patients, so a phone links a patient only when it is unambiguous;
  booking never modifies the patient record.
