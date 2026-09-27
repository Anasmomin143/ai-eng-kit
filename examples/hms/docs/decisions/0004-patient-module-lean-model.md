# 0004 — Patient module: lean model, shared Gender, HMS-flat contract

**Status:** Accepted — reflects the Phase 2 Patient module as built.

> **Amended later in backend#7 (2026-09-21):** the three option tables were dropped — `city`,
> `identity_type`, `insurance_issuer` are now free text on `Patient` (migration `…_patient_text_options`).
> Phone numbers are no longer unique (shared by families), patients get an org-scoped patient ID, and
> **booking no longer upserts patients** — an appointment keeps its own details and links a registered
> patient by phone only when unambiguous. Decisions 2–5 below still hold; decision 1's option tables and
> the "appointment upsert" reasoning in 4 are superseded. Current shape: [../features/patients.md](../features/patients.md).

## Context

The Phase 2 Patient spec (`CLAUDE_PATIENT_API_PHASE_2`) was written against a Django backend and
described a richer model than HMS had (separate `Address`, `HealthInsurance`, `PatientCity`,
`IdentityType`, `InsuranceIssuer` tables; nested `user_post`/`address_post`/`health_insurance_post`
payloads; `{count,next,previous,results}` envelope; gender `MALE/FEML/NSAY`). HMS's existing `Patient`
was minimal and is also written by the appointment-booking flow.

## Decisions

1. **Lean data model.** New patient fields are **scalars on `Patient`** (guardian, email, dob,
   marital_status, occupation, blood_group, emergency_*, identity_number, state, pincode, policy_*). Only
   three **option tables** were added (`PatientCity`, `IdentityType`, `InsuranceIssuer`) — shared/global,
   like `Specialization` — referenced by nullable FK. No separate `Address`/`HealthInsurance` tables.
2. **Keep the shared `Gender` enum** (`MALE/FEMALE/NOT_TO_SAY`). Not forked to the spec's `FEML/NSAY` —
   consistency with Doctor/Appointment and the pre-existing Patient column (see
   [0001](0001-org-tenancy-not-hospital-no-rbac.md)).
3. **HMS-flat contract, not Django.** Name/gender/contact live under a single `user` object (like the
   Doctor DTO); response is `{ count, results }` with a doctors-style `toResponse`. No
   `user_data`/`username`/`uid`/`next`/`previous`.
4. **All new columns nullable; `Patient.address` widened to nullable.** So the appointment upsert (which
   writes firstName/lastName/gender/phoneNumber/address/honorific/alternatePhoneNumber) keeps working
   unchanged. Appointment behavior was not touched.
5. **No OPTIONS/formschema endpoint** (spec said reference-only).

## Consequences

- The three option lists are global (not per-org), matching `Specialization`. If per-org options are
  needed later, that's a new decision + migration.
- Because `address` is now nullable, any future NOT NULL assumption must be re-checked. Booking still
  sends it, so existing rows keep a value.
- The lean model can be expanded to the full spec (structured Address/HealthInsurance) later without
  breaking the current API — added fields would be additive.
