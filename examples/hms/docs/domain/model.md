# Domain model

Source of truth: `backend/prisma/schema.prisma`. This is a compact index — read the schema for exact
field lists.

## Entities & relationships

```
PlatformUser ──< OrganizationAccess >── Organization
                                            │
                 ┌──────────────┬───────────┼──────────────┐
                 ▼              ▼           ▼              ▼
              Doctor         Patient    Appointment     Outpatient
                 │                       │  │            │  │  │
                 └─ (M:N) Specialization │  └─> Doctor   │  │  └─> parent Outpatient (follow-up)
                                         └───> Patient?  │  └────> Doctor
                                            (optional)   └───────> Patient
```

- **`PlatformUser`** (`platform_users`) — identity. `clerkUserId` (`@unique`) is the external identity
  (**never email**). `status` ∈ {`active`, `suspended`}. Created lazily on first `GET /me`
  (`UsersService.findOrCreate`); the user edits their own `name` and `phoneNumber` with `PATCH /me`.
- **`Organization`** (`organizations`) — **the tenant. An organization is a hospital.** `slug @unique`
  (routing), `id` (authorization). Also carries its **configuration** (basic hospital profile:
  `headName`, `license`, `businessIdentificationNumber`, `website`, `helplineNumber`, `helplineEmail`,
  `city`, `state`, `pincode` — all nullable) and **clinic hours** (`opensAt`, `closesAt`,
  `closedWeekdays` — informational, not enforced), edited in place via
  `GET|PATCH /hms/organization/configuration`. `patientCounter` hands out patient numbers.
- **`OrganizationAccess`** (`organization_access`): the user↔org join, unique `[userId, organizationId]`.
  `status` ∈ {`ACTIVE`, `REMOVED`}, and `role` ∈ {`SUPER_ADMIN`, `ADMIN`}, org-scoped. Every member is an
  admin. It also records who added or removed the member (`createdBy`, `removedBy`; a null `createdBy`
  marks the org's creator). There are no permissions. See
  [../decisions/0007-org-scoped-roles-staff-access.md](../decisions/0007-org-scoped-roles-staff-access.md).
- **`OrganizationInvitation`** (`organization_invitations`): a pending invite for an email with no HMS
  account yet. `status` ∈ {`PENDING`, `ACCEPTED`, `REVOKED`}, the `role` it grants, and the Clerk
  invitation id. It is activated on the user's first sign-in. See
  [../features/staff-access.md](../features/staff-access.md).
- **`Specialization`** (`specializations`) — reference data, global (same for every org). **25 rows
  seeded inside migration `20260917025624_doctors`** (id 8 = "General Practitioner/Family Physician").
  M:N with Doctor.
- **`Doctor`** (`doctors`) — belongs to one org. Has `registrationNumber`, `fee`, `experience`,
  `timeSlots String[]` (HH:MM:SS, 5-minute steps), M:N specializations, optional `signatureKey` (R2
  key of the signature image printed on prescriptions), audit cols. `age` is **computed** from `dob` (helper `age()` in
  `doctors.service.ts`), not stored.
- **`Patient`** (`patients`) — belongs to one org; full CRUD at `hms/patient/patients`. `patientNumber`
  (shown as `P-000001`) is unique per org. Phone numbers may be **shared** (indexed, not unique). Rich
  fields (guardian + `guardianRelation`, email, dob, marital_status, occupation, blood_group,
  emergency_*, identity_*, city/state/pincode, insurance_*) are nullable; `city`, `identityType`,
  `insuranceIssuer` are free text. Uses the shared `Gender` enum. See
  [../decisions/0004-patient-module-lean-model.md](../decisions/0004-patient-module-lean-model.md).
- **`Appointment`** (`appointments`) — belongs to one org; refs `doctorId` and an **optional**
  `patientId`. Keeps its own patient details (name, gender, phone, address); linked to a registered
  patient only when exactly one in the org has that phone. `status` ∈ {`ACTIVE`, `COMPLETED`,
  `CANCELLED`, `NO_SHOW`}. Has `tokenNumber` (server-assigned), `appointmentDate`, `timeSlot`.
- **`Outpatient`** (`outpatients`) — one OP visit: patient + doctor (both `Restrict`), `number` unique per
  org, `validity`, visit mode / reference, vitals, one bill (discounts, totals, payment mode), an
  optional `parentId` for follow-up visits, and the **prescription** (JSONB) + `nextVisit`. See
  [../features/outpatients.md](../features/outpatients.md).
- **`SupportTicket`** (`support_tickets`) — a member's ticket to Appzad: subject, description and an
  optional PNG/JPEG/PDF (max 2 MB) stored in R2 under `attachmentKey`, its name and type in the row.
  Write-only through the API; Appzad reads it in the database and opens the file in R2. See [../features/support.md](../features/support.md).

## Enums

`UserStatus {active, suspended}` · `Gender {MALE, FEMALE, NOT_TO_SAY}` ·
`OrganizationAccessStatus {ACTIVE, REMOVED}` · `OrganizationAccessRole {SUPER_ADMIN, ADMIN}` ·
`OrganizationInvitationStatus {PENDING, ACCEPTED, REVOKED}` · `Weekday {MONDAY … SUNDAY}` ·
`Honorific {Mr, Mrs, Ms, Master, Baby, Bo}` · `Occupation` · `BloodGroup` ·
`AppointmentStatus {ACTIVE, COMPLETED, CANCELLED, NO_SHOW}` · `VisitMode {DIRECT, FOLLOW_UP, APPOINTMENT}` ·
`ReferenceType {DIRECT, REFERRAL}` · `PaymentMode {SELF, CASH, CARD, UPI, NETBNK, CHEQUE}`.

## Tenancy-critical invariants (do not break)

- Every tenant-owned row carries `organizationId`. **Every query must filter by it** (no RLS safety net).
- **Uniqueness is per-org, on purpose:** `@@unique([organizationId, registrationNumber])` (doctors),
  `@@unique([organizationId, patientNumber])` (patients), `@@unique([organizationId, number])`
  (outpatients). The same value can exist in different orgs — a global unique would let a 409 leak
  another org's data.
- **One ACTIVE appointment per (org, doctor, date, slot)** is enforced by a **partial unique index**
  (`WHERE status='ACTIVE'`) that exists **only in raw SQL migration** — it is *invisible* in
  `schema.prisma`. See [../database/conventions.md](../database/conventions.md).

## Not modeled yet

No lab, pharmacy, billing beyond the OP bill, departments, non-admin roles, or permissions. These
are roadmap/future scope (see `roadmap/hms-v1/ROADMAP.md`).
