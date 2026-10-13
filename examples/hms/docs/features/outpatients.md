# Feature: Outpatients (OP) + digital prescription

An OP is one clinical encounter: a patient seen by a doctor, with vitals and one bill on the row. The
doctor's **prescription** for that visit is configured from the OP and printed as an A4 PDF.

## Behavior

- CRUD @ `hms/patient/outpatients` (list filters, numbering, validity: see `backend/README.md`).
- **Validity** (*Valid till*) is set once, when the OP is created: OP day (India time) + the
  organization's *Outpatient Validity* (Settings → Administration, `op_validity_days`, default 7),
  read inside the create transaction. Changing the setting later never recalculates existing OPs.
- `?patient=<id>` lists one patient's OPs, newest first; it feeds the patient page's **OPD history**
  ([patients.md](patients.md)). It's an extra condition on the org-scoped query, so another org's
  patient id returns `count: 0`.
- **Active OP warning** on Create OP (never on Modify): if the patient already has an OP valid today
  (`?patient=<id>&active=true&page_size=1`, with any doctor), the form names the newest one and the
  number of others and asks *Create anyway* / *Go back*. The warning is advisory, so the server
  doesn't restrict creating, and a failed lookup saves as usual. Same pattern as the patients'
  duplicate warning (`findActiveOutpatient` in `actions.ts`, backend#77).
- **Prescription** is stored whole on the OP (`outpatients.prescription` JSONB + `next_visit` date).
  It's written through the ordinary `PATCH /outpatients/:id` with `{ prescription, next_visit }`, so
  nothing else on the OP is touched. Sending `prescription` replaces the previous one, and `null` clears
  it. It can be edited indefinitely: there's no draft/final/locked state and no history.
- Clinical text keeps the legacy API names; only the UI labels changed: `complaints` (Chief
  Complaints), `previous_health_history` (Past Medical History), `diagnosis`, `investigations`,
  `advises` (Advice). Plain multiline text, no rich text.
- Medicines are free text (no medicine master). Required: `name`, `dosage`, `frequency`. Codes:
  - `route`: `ORAL, TOPICAL, INHALATION, INJECTION, SUBLINGUAL, RECTAL, OPHTHALMIC, OTIC, NASAL, OTHER`
  - `timing`: `BEFORE_FOOD, AFTER_FOOD, EMPTY_STOMACH`
  - `frequency`: `ONCE_DAILY, TWICE_DAILY, THRICE_DAILY, FOUR_TIMES_DAILY, EVERY_X_HOURS` (+ required
    `interval_hours`), `ALTERNATE_DAYS, WEEKLY` (+ optional `weekday`), `SPECIFIC_DATE` (+ required
    `specific_date`), `AS_NEEDED, OTHER`
  - `duration` + `duration_unit` (`DAYS, WEEKS, MONTHS`) are required except for `SPECIFIC_DATE` and
    `AS_NEEDED`. Optional `strength` and `instructions`.
  - The server stores every key, with blanks as null, and drops a schedule detail that doesn't belong
    to the frequency (e.g. a weekday on a daily medicine).
- **PDF** (`GET …/:id/prescription`) is generated on demand and never stored. With a saved prescription
  it prints the clinical sections, the Rx table, Advice and Next Visit. Without one it's the blank
  handwritten pad, so Download works either way.

## Where the code is

**Backend** (`backend/src/outpatients/`, `backend/src/reports/`):
- `outpatients.dto.ts`: `PrescriptionDto` / `PrescriptionMedicineDto` (conditional rules via
  `@ValidateIf` + `@IsDefined`, which PATCH's `skipUndefinedProperties` does not skip).
- `outpatients.service.ts`: `toPrescription()` (stored shape), `prescriptionReport()` / `frequencyLabel()`
  (PDF view model), `toResponse()` returns `prescription` + `next_visit`.
- `reports/op-prescription.html`: the Handlebars template (digital content or blank pad).
- Migration `prisma/migrations/20260926183358_outpatient_prescription`.

**Frontend** (`webapp/app/(hms)/(shell)/org/[slug]/outpatients/`):
- `prescription-modal.tsx`: **Configure Prescription** modal. It loads the OP when opened (loading
  state, never an empty form first), keeps medicines in local state (add/edit/remove), and saves once.
  The medicine editor is its own `<form>` beside the prescription form, because forms can't nest.
- `prescription.ts`: types, option codes/labels, `scheduleLabel`/`durationLabel`.
- `actions.ts`: `savePrescription()` (an entirely empty prescription is sent as `null`),
  `findActiveOutpatient()` (the active OP warning, used by `outpatient-form.tsx`).
- Entry points: the detail page's Actions menu and its **Prescription** summary card (`detail.tsx`). The
  list row's `•••` menu is View / Modify / Delete / Download only (`outpatients-list.tsx`).

## Gotchas

- The phase-3 spec was written against a Django reference (`op_prescription/`,
  `report_digital_prescription/`, `POST …/:id/`). None of those exist here. The existing OP PATCH and
  PDF routes were reused instead.
- Legacy prescriptions stored display strings (`"Daily"`, `"After food"`, `"3"` as duration). If old data
  is ever imported, map it to the codes above (`Daily`→`ONCE_DAILY`, `Alternative day`→`ALTERNATE_DAYS`,
  `Weekly`→`WEEKLY`, `Months`→`MONTHS`, …) and parse the duration to an integer.
- No regulatory/e-prescription compliance is claimed.
