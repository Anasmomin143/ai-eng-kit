# Database conventions (backend)

## Stack

- **PostgreSQL 18** (Neon production 18.6; the CI e2e service is `postgres:16`) + **Prisma 7** with the **new generator** (`provider = "prisma-client"`, output to
  `backend/src/generated/prisma`, gitignored). Uses the **`@prisma/adapter-pg` driver adapter**, not the
  default engine.
- **ESM project** (`"type": "module"`). In `.ts` source, **relative imports use `.js` extensions**
  (e.g. `import { X } from './foo.js'`). New files must follow this or imports break at runtime.

## Connection & env

- **No single `DATABASE_URL`.** The URL is assembled from **`RDB_HOST`, `RDB_PORT`, `RDB_NAME`,
  `RDB_USER`, `RDB_PASSWORD`** in `backend/src/database/database-url.ts` (user/password URL-encoded).
  - App runtime: `backend/src/database/prisma.service.ts` (`new PrismaPg({ connectionString })`).
  - CLI/migrations: `backend/prisma.config.ts` (sets `datasource.url` for the CLI).
- The schema's `datasource` has **no `url`, no `directUrl`, no `shadowDatabaseUrl`** — injected at runtime.
- Local dev DB (per README): user `hms` / password `hms` / db `hms` on `localhost:5432`.
- Production is Neon; nightly encrypted backups and the restore steps: [backup.md](backup.md).

## Commands

```bash
npx prisma generate                       # regenerate client (after schema edits)
npx prisma migrate deploy                 # apply existing migrations (setup / CI / prod)
npx prisma migrate dev --name <change>    # create + apply a new migration in dev
```

There is **no `seed` script** and **no `prisma/seed.ts`**. The only seed data (25 specializations) is
`INSERT`ed **inside migration `20260917025624_doctors`**, with `setval` on the sequence. If you add
reference data, follow that pattern (seed in a migration) unless you introduce a real seed script.

## Gotchas that bite

- **The most important constraint is invisible in `schema.prisma`.** The rule "one ACTIVE appointment
  per (org, doctor, date, slot)" is a **partial unique index** created in raw SQL
  (`appointments_active_slot ... WHERE status = 'ACTIVE'`) in migration
  `20260918190000_organization_access`. Reading only the Prisma schema will miss it. Appointment booking
  also uses **`pg_advisory_xact_lock`** inside a transaction for token numbering, relying on this index
  as the final conflict guard (→ 409). Staff invitations have another index like it: one `PENDING`
  invitation per `(organization_id, lower(email))`, in migration `20260928192937_staff_access_management`.
- **Per-org uniqueness** (`[organizationId, registrationNumber]`, `[organizationId, phoneNumber]`) is
  deliberate — a global unique was removed to avoid leaking another org's data via a 409.
- **FKs are `onDelete: Restrict`** for appointments/patients → deleting a doctor with appointments is a
  409, not a cascade. Doctor delete is a **hard delete** today (TODO in `doctors.service.ts` to switch to
  a status field once appointments exist — the codebase's TODO keyword is `ponytail`).
- **No RLS.** Isolation is the service-query `organizationId` filter. Never write a query that omits it.
