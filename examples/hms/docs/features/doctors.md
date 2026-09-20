# Feature: Doctors (+ Specializations)

Manage the doctors in an organization and their offered time slots. Specializations are global
reference data.

## Behavior

- List with pagination (`page`, `page_size=15`), `search`, and `created_from`/`created_to` date filters.
- Create / edit / delete a doctor. Delete is a **hard delete** and is **blocked (409) if the doctor has
  appointments** (FK `Restrict`) — the UI surfaces this as `?error=has-appointments`.
- A doctor has M:N **specializations** (chosen from the 25 seeded options) and a `timeSlots` list
  (30-min grid, HH:MM:SS). `age` is computed from `dob`, not stored.
- Slot availability for booking: `GET /hms/staff/doctors/:id/slots/:date` returns the doctor's offered
  slots for that date minus already-booked ones.

## Where the code is

**Backend** (`backend/src/doctors/`):
- `doctors.controller.ts` — `@UseGuards(OrgAccessGuard)` @ `hms/staff/doctors`; also `slots/:id/.../:date`.
- `specializations.controller.ts` — `@ hms/specializations` (org-independent, read-only).
- `doctors.service.ts` — org-scoped queries, `dbError()` mapping, `age()` helper, `partialDoctorPipe`.
- `doctors.dto.ts` — `DoctorDto`, `DoctorUserDto`, `DoctorListQuery`.

**Frontend** (`webapp/app/(hms)/(shell)/org/[slug]/doctors/`):
- `page.tsx` (list) · `new/page.tsx` (create) · `[id]/page.tsx` (edit/detail) ·
  `doctor-form.tsx` (shared client form, includes the `ChipSelect` for specializations & slots) ·
  `actions.ts` (`saveDoctor`, `deleteDoctor`).

## Gotchas

- Reg number is unique **per org** (`[organizationId, registrationNumber]`) → a 409 on create means a
  duplicate *within this org* only.
- The edit page is also the "detail" view — there is no separate read-only detail.
- Slot options are generated as 48 half-hour values on the client; the backend validates against the
  `TIME_SLOT` regex.
