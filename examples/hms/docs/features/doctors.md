# Feature: Doctors (+ Specializations)

Manage the doctors in an organization and their offered time slots. Specializations are global
reference data.

## Behavior

- List with pagination (`page`, `page_size=15`), `search`, and `created_from`/`created_to` date filters.
- Create / edit / delete a doctor. Delete is a **hard delete** and is **blocked (409) if the doctor has
  appointments or OP visits** (FK `Restrict`) — the UI surfaces this as `?error=has-appointments`.
- A doctor has M:N **specializations** (chosen from the 25 seeded options) and a `timeSlots` list
  (HH:MM:SS, in 5-minute steps). `age` is computed from `dob`, not stored. Phones are stored as E.164.
- Optional **signature** (an image drawn or uploaded via `components/hms/signature-pad.tsx`), printed on
  the OP prescription PDF when set (backend#15 · webapp#12). It travels as a data URL; the backend
  accepts it only if it is a real PNG/JPEG (`checkImage` in `src/common/image.ts`, the same check as the
  report logo): the PDF renderer would otherwise fetch whatever URL was saved there. Anything else →
  `400` `message: { signature }`. The image is stored in R2 and the row keeps `signature_key`
  ([file storage](../operations/file-storage.md), backend#107); R2 unavailable → `503`. Only one doctor
  (`GET /:id`, create, update) returns `signature`; list rows leave it out.
- **Slot generator** on the doctor form: Start / End / every 10, 15, 30 or 60 min adds slots to the
  current chips. End is exclusive and may be midnight. Slots outside the org's opening hours
  (`opens_at`/`closes_at` from Configurations) show as amber chips with a warning that doesn't block
  saving (`lib/slots.ts`: `generateSlots`, `outsideHours`; webapp#34 · backend#43).
- Slot availability for booking: `GET /hms/staff/doctors/:id/slots/:date` returns the doctor's offered
  slots for that date minus already-booked ones.

## Where the code is

**Backend** (`backend/src/doctors/`):
- `doctors.controller.ts` — `@UseGuards(OrgAccessGuard)` @ `hms/staff/doctors`; the same file declares
  the specializations controller (`@ hms/specializations`, org-independent, read-only). The slots route
  lives in `appointments/appointments.controller.ts`.
- `doctors.service.ts` — org-scoped queries, `dbError()` mapping, `age()` helper (`partialDoctorPipe`
  is in the controller).
- `doctors.dto.ts` — `DoctorDto`, `DoctorUserDto`, `DoctorListQuery`.

**Frontend** (`webapp/app/(hms)/(shell)/org/[slug]/doctors/`):
- `page.tsx` + `doctors-list.tsx` (list) · `new/page.tsx` (create) · `[id]/page.tsx` + `detail.tsx`
  (read-only detail) · `[id]/edit/page.tsx` (edit) · `[id]/created`, `[id]/updated` (success panels) ·
  `doctor-form.tsx` (shared client form, includes the `ChipSelect` for specializations & slots) ·
  `actions.ts` (`saveDoctor`, `deleteDoctor`).

## Gotchas

- Reg number is unique **per org** (`[organizationId, registrationNumber]`) → a 409 on create means a
  duplicate *within this org* only.
- Slots off the half-hour grid (10/15-minute steps) only exist once generated, so the schedules
  `ChipSelect` is controlled and draws its chips from the selection. The backend validates against the
  `TIME_SLOT` regex (5-minute steps) and compares slots as strings, so availability and the booking
  unique index need nothing more.
