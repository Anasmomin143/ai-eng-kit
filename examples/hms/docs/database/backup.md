# Database backup and restore (production)

The production database is **Neon Postgres** (region Singapore). Railway only runs the API container,
so Railway's volume backups do not apply ([0008](../decisions/0008-hosting.md)). Ticket: backend#52.

## What protects the data

| Layer | Covers | Retention | Restores to |
|---|---|---|---|
| Neon instant restore (point-in-time) | A mistake noticed quickly (bad migration, wrong delete) | **6 hours** on the Free plan | Any second in that window |
| Nightly encrypted `pg_dump` → Cloudflare R2 (`backend/.github/workflows/backup.yml`) | Anything older, or losing the Neon project | **7 days** (bucket lifecycle rule) | The last 02:00 IST dump (RPO up to 24 h) |
| Nightly copy of the files bucket → the same R2 bucket under `files/` (same workflow) | Losing the files bucket (report images, signatures, attachments) | **Kept** (the lifecycle rule covers only `daily/`) | Every file up to the last 02:00 IST run |

- **Schedule:** daily at 02:00 IST (`30 20 * * *` UTC), plus a manual **Run workflow** button. Scheduled
  runs only fire from the default branch (`main`), so the job is live only after a develop → main release.
- **What is stored:** `daily/appzad-<UTC timestamp>.dump.age` — a `pg_dump --format=custom` of the whole
  database, encrypted with `age` on the runner. R2 never holds a dump in plaintext; nothing is kept as a
  GitHub artifact. Plus `files/<key>`: each file from the files bucket, as stored there (not encrypted,
  like the source; [file storage](../operations/file-storage.md)), copied once and never deleted. That
  step needs the `FILES_R2_*` secrets and variable, and skips with a warning until they are set. The job refuses to upload a dump that `pg_restore` cannot read or that lacks `patients`,
  `appointments` or `outpatients`.
- **Failure notice:** GitHub emails the person who last changed the workflow's `cron` line when a
  scheduled run fails. Seven failed nights in a row means the lifecycle rule has removed every backup, so
  act on the first email.
- **Who can restore:** whoever holds the `age` private key **and** can open the R2 bucket. Key holders:
  _record the two names here at setup_.
- **When moving Neon to the paid Launch plan:** set the history window to 7 days and add a daily
  scheduled snapshot (7-day retention) in Neon's Backup & Restore page; keep this job as the off-site copy.

## One-time setup (done by a person; values never go in git or chat)

1. **Encryption key.** On a trusted machine: `age-keygen -o appzad-backup.key`. It prints the public key
   (`age1…`). Store the whole key file in the team password manager, shared with a second person, then
   delete the local file. **Losing it makes every backup unreadable.**
2. **R2 bucket** (Cloudflare dashboard → R2): create a private bucket, location hint Asia-Pacific.
   Settings → **Object lifecycle rules** → add a rule: prefix `daily/`, delete objects **7 days** after
   upload. Then **Manage API tokens** → create a token with **Object Read & Write** on this bucket only.
   Note the Access Key ID, Secret Access Key and the S3 endpoint
   (`https://<account id>.r2.cloudflarestorage.com`).
3. **Read-only database role**, created **in SQL**, not on Neon's Roles page: roles made there join
   `neon_superuser`, which can write every table. In the SQL Editor, as the database owner `neondb_owner`
   (the role in Railway's `RDB_USER`, owner of every table):

   ```sql
   CREATE ROLE backup_reader WITH LOGIN;
   GRANT CONNECT ON DATABASE <database> TO backup_reader;
   GRANT USAGE ON SCHEMA public TO backup_reader;
   GRANT SELECT ON ALL TABLES IN SCHEMA public TO backup_reader;
   GRANT SELECT ON ALL SEQUENCES IN SCHEMA public TO backup_reader;
   -- Tables added by later migrations (run by the owner) are readable too:
   ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO backup_reader;
   ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON SEQUENCES TO backup_reader;
   ```

   SQL-created roles don't appear on the Roles page, so set the password in SQL too, and keep it out of
   chat and git: generate it with `openssl rand -base64 32 | tr -d '/+=' | cut -c1-32 | pbcopy` (copied,
   never shown), run `ALTER ROLE backup_reader WITH PASSWORD '<paste>';`, then **delete that query from the
   SQL Editor's History** (⋮ → Delete), and paste the same value into `BACKUP_DB_PASSWORD`.
   If a future migration ever creates a table the role cannot read, `pg_dump` fails and so does the job.
   Done 2026-10-14: `backup_reader` is not a superuser, has no role memberships, reads all 13 tables and
   can write none.
4. **GitHub** (`appzad-org/backend` → Settings → Secrets and variables → Actions):

   | Kind | Name | Value |
   |---|---|---|
   | Secret | `BACKUP_DB_HOST` | Neon **direct** host (pooling off): `<endpoint id>.ap-southeast-1.aws.neon.tech` |
   | Secret | `BACKUP_DB_NAME` | Database name |
   | Secret | `BACKUP_DB_USER` / `BACKUP_DB_PASSWORD` | `backup_reader` and its password |
   | Secret | `BACKUP_R2_ENDPOINT` | The R2 S3 endpoint |
   | Secret | `BACKUP_R2_ACCESS_KEY_ID` / `BACKUP_R2_SECRET_ACCESS_KEY` | The R2 token |
   | Variable | `BACKUP_R2_BUCKET` | Bucket name |
   | Variable | `BACKUP_AGE_RECIPIENT` | The `age1…` public key (not secret) |

5. **First run:** Actions → **Database backup** → Run workflow. Check the object appears in the bucket.
   The job pins `PG_MAJOR: "18"` (Neon runs 18.6 as of 2026-10-14); raise it if Neon's Postgres major version is ever upgraded.

## Restore

Needs `age` and a Postgres 18+ client (`brew install age postgresql@18`). The decrypted file contains
patient data: keep it on one trusted machine, never commit it or paste it anywhere, delete it after.

1. **Download** the wanted `daily/….dump.age` from the R2 dashboard.
2. **Decrypt:** `age --decrypt --identity appzad-backup.key --output restore.dump <file>.dump.age`
3. **Target:** in Neon create a branch (or a new project, if the original is gone), and in it an
   **empty** database. Use its direct connection details.
4. **Load:** with `PGHOST`, `PGDATABASE`, `PGUSER`, `PGPASSWORD` set for that target and `PGSSLMODE=require`:
   `pg_restore --no-owner --no-acl --exit-on-error -d "$PGDATABASE" restore.dump`
5. **Check:** from `backend/`, with `RDB_*` pointed at the target, `npx prisma migrate status` must say
   the schema is up to date (an older backup lists the migrations added since; `npx prisma migrate deploy`
   applies them). Compare row counts with the source:

   ```sql
   SELECT (SELECT count(*) FROM patients) AS patients,
          (SELECT count(*) FROM appointments) AS appointments,
          (SELECT count(*) FROM outpatients) AS outpatients;
   ```

   For a drill, take a fresh manual backup first so the counts are comparable. Never run `npm run test:e2e`
   against a restored or production database.
6. **Drill:** delete the scratch branch and `restore.dump`. **Real recovery:** set Railway's `RDB_HOST`,
   `RDB_NAME`, `RDB_USER`, `RDB_PASSWORD` to the restored database and redeploy; the pre-deploy
   `npx prisma migrate deploy` applies any newer migrations. Check `/api/v1/health` and sign in. Data
   written after the dump is lost.

## Test restores

| Date | Source | Result |
|---|---|---|
| 2026-10-14 | Local dev database (fake data), same commands as the workflow, read-only role | Restored; counts matched (126 / 124 / 110); `migrate status` up to date |
| 2026-10-14 | Production backup `daily/appzad-2026-10-13T2250Z.dump.age` (first run, Actions run 38480425454), decrypted and restored into a scratch **local** database (`appzad_prod_restore`, to be dropped after inspection) | 13 tables; counts matched Neon at 23:04 UTC: patients 47, appointments 41, outpatients 37, organizations 7; `migrate status` up to date |
