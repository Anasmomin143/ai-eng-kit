# Domain model

Source of truth: `backend/prisma/schema.prisma`. This is a compact index — read the schema for exact
field lists.

## Entities & relationships

```
PlatformUser ──< OrganizationAccess >── Organization
                                            │
                          ┌─────────────────┼─────────────────┐
                          ▼                 ▼                 ▼
                       Doctor            Patient          Appointment
                          │                                 │  │
                          └── (M:N) Specialization          │  └──> Doctor
                                                            └─────> Patient
```

- **`PlatformUser`** (`platform_users`) — identity. `clerkUserId` (`@unique`) is the external identity
  (**never email**). `status` ∈ {`active`, `suspended`}. Created lazily on first `GET /me`
  (`UsersService.findOrCreate`).
- **`Organization`** (`organizations`) — **the tenant. An organization is a hospital.** `slug @unique`
  (routing), `id` (authorization). 
- **`OrganizationAccess`** (`organization_access`) — join of user↔org, unique `[userId, organizationId]`,
  `status` ∈ {`ACTIVE`, `REMOVED`}. **This is the whole access model — no roles, no permissions.**
- **`Specialization`** (`specializations`) — reference data, global (same for every org). **25 rows
  seeded inside migration `20260917025624_doctors`** (id 8 = "General Practitioner/Family Physician").
  M:N with Doctor.
- **`Doctor`** (`doctors`) — belongs to one org. Has `registrationNumber`, `fee`, `experience`,
  `timeSlots String[]` (HH:MM:SS, 30-min grid), M:N specializations, audit cols. `age` is **computed**
  from `dob` (helper `age()` in `doctors.service.ts`), not stored.
- **`Patient`** (`patients`) — belongs to one org. **No controller/endpoints.** Patients are
  **created/upserted by phone number as a side effect of booking an appointment.** There is no
  standalone patient CRUD in V1.
- **`Appointment`** (`appointments`) — belongs to one org; refs `patientId`, `doctorId`. `status` ∈
  {`ACTIVE`, `COMPLETED`, `CANCELLED`, `NO_SHOW`}. Has `tokenNumber` (server-assigned),
  `appointmentDate`, `timeSlot`.

## Enums

`UserStatus {active, suspended}` · `Gender {MALE, FEMALE, NOT_TO_SAY}` ·
`OrganizationAccessStatus {ACTIVE, REMOVED}` · `Honorific {Mr, Mrs, Ms}` ·
`AppointmentStatus {ACTIVE, COMPLETED, CANCELLED, NO_SHOW}`.

## Tenancy-critical invariants (do not break)

- Every tenant-owned row carries `organizationId`. **Every query must filter by it** (no RLS safety net).
- **Uniqueness is per-org, on purpose:** `@@unique([organizationId, registrationNumber])` (doctors),
  `@@unique([organizationId, phoneNumber])` (patients). The same reg number / phone can exist in
  different orgs — a global unique was explicitly removed so a 409 can't leak another org's data.
- **One ACTIVE appointment per (org, doctor, date, slot)** is enforced by a **partial unique index**
  (`WHERE status='ACTIVE'`) that exists **only in raw SQL migration** — it is *invisible* in
  `schema.prisma`. See [../database/conventions.md](../database/conventions.md).

## Not modeled yet

No encounters, prescriptions, lab, billing, invitations, departments, or roles/permissions. These are
roadmap/future scope, not V1.
