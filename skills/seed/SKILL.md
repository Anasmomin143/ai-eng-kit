---
name: seed
description: Fill the LOCAL development database with realistic demo data using the project's own seed command — dry run first, then clear-and-seed or add-on-top after the user picks, never against a non-local database. Use when the user asks for dummy, demo, sample or seed data, or the app looks empty after a database reset.
license: MIT
compatibility: Needs the project's seed command (the seed.<repo> Kit setting, or a seed script the project already has) and a local database.
allowed-tools: Read, Bash(cd *), Bash(npx *), Bash(npm run *), Bash(pnpm *), Bash(yarn *), Bash(make *), Bash(python *), Bash(uv run *), Bash(bundle exec *)
---

# Seed

**Project playbook.** If the project has `docs/kit/seed.md` (or the folder the `playbooks` Kit
setting names), read it first: its seed command, flags, target selection and safety guard win.

Settings used: `seed.<repo>` (the command, run from inside that repo, e.g. `npx tsx prisma/seed.ts`,
`python manage.py loaddata demo`, `bin/rails db:seed`), `seed.<repo>.dry-run` (the flag that previews
without writing, when the seeder has one), `seed.<repo>.keep` (the flag that adds on top instead of
clearing). Without `seed.*`, look for the project's own seed script (a `db:seed` / `seed` package
script, a Makefile target, `prisma/seed.*`, `db/seeds.rb`, fixtures); if there is none, say so and
offer to plan one with the `feature` skill instead of inventing data by hand.

## Steps

1. **Check the target is local.** Read the database host from the repo's `.env` by key name only
   (never print values or secrets). Anything other than `localhost`, `127.0.0.1`, `::1`, a
   `.localhost`/`.test` name or a local socket → **stop**: never seed a shared or production database,
   and never loosen a seeder's host guard to make it run.
2. **Dry run first**, when the seeder supports one: report which tenant/account it targets and how
   many rows a clear would delete.
3. **Ask which mode**, with the dry-run numbers:
   - **clear + seed** — deletes the demo-able data first. Destructive for that local database, so
     get an explicit yes that names what will be deleted.
   - **add on top** — inserts without deleting; numbering continues from existing rows.
4. Run it and report the counts it prints. If it fails, show the error and the likely cause (migrations
   not applied → offer the `dev` skill's preflight).

Seed data looks real (plausible names, dates, amounts in the product's formats) but is never real
personal data. A seeder that only exists locally (kept out of git on purpose) stays out of git: don't
commit it.
