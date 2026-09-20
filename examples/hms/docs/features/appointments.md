# Feature: Appointments

Book and manage patient appointments with a doctor in a given slot. Patients are created/updated as a
side effect of booking (there is no standalone patient module).

## Behavior

- List with pagination (`page`, `page_size=15`), `search` (matches patient name/phone, doctor name, or
  token number), `upcoming_appointments`, and `date_from`/`date_to` filters.
- **Book (POST):** validates the doctor exists in the org and the slot is one the doctor offers,
  **upserts the patient by phone number**, assigns a server-side `token_number`, and creates the
  appointment with `status = ACTIVE`. Booking is **concurrency-safe**: a transaction takes a
  `pg_advisory_xact_lock` for token sequencing and relies on the **partial unique index**
  (`WHERE status='ACTIVE'`) as the final guard → **409** if the slot is already taken.
- **Edit (PATCH):** partial; re-checks availability when doctor/date/slot changes (409 on conflict).
- **Delete:** hard delete (204).
- Statuses: `ACTIVE`, `COMPLETED`, `CANCELLED`, `NO_SHOW`.

## Where the code is

**Backend** (`backend/src/appointments/`):
- `appointments.controller.ts` — `@UseGuards(OrgAccessGuard)` @ `hms/patient/appointments`.
- `appointment-slots.controller.ts` — `@ hms/staff/doctors/:id/slots/:date`.
- `appointments.service.ts` — booking transaction + advisory lock, patient upsert, `dbError()`,
  `partialAppointmentPipe`.
- `appointments.dto.ts` — `AppointmentDto`, `AppointmentListQuery`.

**Frontend** (`webapp/app/(hms)/(shell)/org/[slug]/appointments/`):
- `page.tsx` (list) · `new/page.tsx` (book) · `[id]/page.tsx` (edit) ·
  `appointment-form.tsx` (client form with dynamic slot picker) ·
  `actions.ts` (`saveAppointment`, `deleteAppointment`, `getSlots`).
- `getSlots` is a **server action called from the client** as doctor+date change; renders available
  slots as selectable buttons (submit disabled until a slot is chosen).

## Gotchas

- The slot-conflict guarantee is the **SQL-only partial unique index** — not visible in
  `schema.prisma` (see [../database/conventions.md](../database/conventions.md)).
- The frontend maps **409 → `time_slot` conflict** and **404 → unknown `doctor`** into field errors; keep
  those status meanings stable.
- Patient identity is **phone number** — booking with an existing phone updates that patient.
