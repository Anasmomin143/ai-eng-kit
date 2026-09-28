---
name: hms-seed
description: Fill the user's HMS organization with realistic demo data (doctors, patients, appointments, outpatients, org profile) in the LOCAL dev database. Use when the user asks for dummy/demo/sample/seed data, or the app looks empty after a DB reset.
argument-hint: [keep] [org <slug>]
allowed-tools: Read, Bash(npx --yes tsx prisma/seed.ts*), Bash(cd backend && npx --yes tsx prisma/seed.ts*)
---

# HMS seed

The seeder is `backend/prisma/seed.ts` — **local-only, never committed** (ignored via `backend/.git/info/exclude`;
no `db:seed` script or `tsx` dependency in `package.json`). Run it with `npx --yes tsx prisma/seed.ts`. It:
- refuses to run unless `RDB_HOST` is a local host,
- targets the org of the one non-test user (clerk id not starting `user_e2e_`); `--clerk-user <id>` /
  `--org <slug>` pick explicitly when that's ambiguous,
- inserts 8 doctors, 40 patients, 36 appointments, 30 outpatients with realistic Indian names, and
  fills only the **empty** org profile fields (never overwrites a real profile or the org name),
- uses the app's own numbering (patient counter, per-doctor/day tokens, YYMMDD OP numbers), so rows
  look exactly like ones the UI created.

## Steps

1. **Dry run first** (from `backend/`): `npx --yes tsx prisma/seed.ts`. It prints the target org and how many
   rows a clear would delete, then exits 2 without changing anything.
2. **Confirm with the user** which mode they want, using the dry-run numbers:
   - **clear + seed** (`--yes`): deletes that org's doctors/patients/appointments/outpatients first.
     Destructive for that org, so get an explicit yes.
   - **add** (`--keep`): inserts on top, and all numbering continues from existing rows.
   Pass `--org <slug>` / `--clerk-user <id>` if the dry run asked for them.
3. Run it: `npx --yes tsx prisma/seed.ts --yes` or `--keep`. Report the counts line it prints.

Never point it at a non-local database, and never loosen the host guard to get it to run.
