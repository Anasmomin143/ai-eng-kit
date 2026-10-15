# File storage (Cloudflare R2)

Hospital logos and letterheads, doctor signatures and support-ticket attachments are stored in a
private Cloudflare R2 bucket. Their database rows keep only the object key (tickets also keep the file
name and type). The API is unchanged: layouts and doctors still send and return images as data URLs,
and a ticket's attachment is still a multipart upload. Ticket: backend#107. Code: `backend/src/storage/`.

## How it works

| File | Row column | Key |
|---|---|---|
| Report logo / letterhead | `report_layouts.logo_key`, `custom_header_key` | `orgs/<org>/report-layouts/op_prescription/<logo\|custom-header>-<sha256>.<png\|jpg>` |
| Doctor signature | `doctors.signature_key` | `orgs/<org>/doctors/signature-<sha256>.<png\|jpg>` |
| Support attachment | `support_tickets.attachment_key` | `orgs/<org>/support-tickets/<random uuid>.<png\|jpg\|pdf>` |

- **Tenant isolation:** keys are built on the server from the organization `OrgAccessGuard` resolved,
  never taken from a request, and a key is only read back from a row loaded in the caller's
  organization. The bucket has no public access and no signed links.
- **Nothing is deleted.** Replacing or removing an image points the row at the new key (or none); the
  old file stays. Image keys are content-addressed and the files are a few KB, so this costs nothing,
  and a database restored to any point still finds its files. Cleaning up files nothing points at (for
  a DPDP erasure request, or a deleted doctor or organization) is a follow-up.
- **Stored as uploaded, no extra compression.** The raw bytes are about 25% smaller than the base64 the
  database held. PNG, JPEG and PDF are already compressed (gzip saved 0–9% on real files), and the
  webapp already shrinks logos and letterheads (`webapp/lib/image.ts`).
- **No app-level encryption:** R2 encrypts at rest, the same protection Neon gives all patient data.
- **Prescriptions** read the letterhead, logo and signature through an in-memory cache (32 MB, by key),
  so repeat prints read nothing from R2 or Neon. If R2 fails, the PDF prints without that image.
- **R2 failures:** a save or upload answers `503` with a plain sentence under the field ("The image
  couldn't be saved. Try again in a minute."), and nothing is saved. Opening a layout or a doctor whose
  image R2 can't serve is a `503` too, so a save can't clear an image the form failed to show. Logs name
  only the method and HTTP status, never the key, bucket or file.
- **Missing configuration** doesn't stop the API from starting: it logs a warning, and file saves answer
  `503`.
- **Cost:** R2's free tier (10 GB-month, 1M writes, 10M reads, free downloads) covers this for years.
  Use the Standard storage class: Infrequent Access charges a 30-day minimum and a fee for every read.

## Setup (once per environment, by the owner)

1. **Bucket.** Cloudflare dashboard → R2 → **Create bucket**: `appzad-files` (production) or
   `appzad-files-dev` (local development), location hint **Asia-Pacific**, default storage class
   **Standard**. Leave public access off (no public development URL, no custom domain) and add no
   lifecycle rule.
2. **App token.** R2 → **Manage API tokens** → create a token with **Object Read & Write**, applied to
   this bucket only. Note the Access Key ID and Secret Access Key, and the account ID (in the S3 endpoint
   `https://<account id>.r2.cloudflarestorage.com`).
3. **Railway** (API service → Variables): `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`,
   `R2_BUCKET`. **Local:** the same four in `backend/.env`, pointing at the dev bucket. Without them,
   saving an image or attachment answers `503`; everything else works.
4. **Backup token** (production only): another token with **Object Read only**, on the files bucket only.
   In the backend repo → Settings → Secrets and variables → Actions add the secrets
   `FILES_R2_ACCESS_KEY_ID` and `FILES_R2_SECRET_ACCESS_KEY` and the variable `FILES_R2_BUCKET`. The job
   reuses `BACKUP_R2_ENDPOINT` (same account). Until these are set, the backup job skips the files with a
   warning ([backup.md](../database/backup.md)).

## Moving the existing files (backend#107)

The files used to live in the rows themselves. They moved in two deploys:

1. **Deploy 1** (backend#108, released in backend#109) added the key columns. New saves went only to R2,
   and reads fell back to the old columns. A one-off script (`src/storage/move-files-to-r2.ts`, removed
   in deploy 2, still in git history) then copied every existing file to R2 in production on 2026-10-14:
   4 report images (logos and letterheads), 3 signatures, no attachments. Its `--check` re-read each one
   from R2 and matched it with the database copy, and the backup job copied them all under `files/` in
   the backup bucket.
2. **Deploy 2** (migration `20261014213330_drop_file_columns`) drops `report_layouts.logo`,
   `custom_header`, `doctors.signature`, `support_tickets.attachment_data` and the fallback code. Deploy
   it at a quiet time: until the new version takes over, the old one still reads those columns, so
   opening, saving or deleting a single doctor, opening or saving the report layout and printing a
   prescription answer 500; lists, appointments, OPs and support tickets keep working. Then, in the
   Neon SQL editor, note the sizes from
   `select pg_size_pretty(pg_total_relation_size('doctors')), pg_size_pretty(pg_total_relation_size('report_layouts')), pg_size_pretty(pg_total_relation_size('support_tickets'));`,
   run `VACUUM FULL report_layouts, doctors, support_tickets;` (dropping a column doesn't free its
   space until the table is rewritten; these tables are small), and run the size query again: it should
   drop.

**Rolling back deploy 2** is not a plain redeploy: the older code reads the dropped columns. Roll forward
with a fix instead.

## Reading a support attachment

Find the ticket's `attachment_key` (and `attachment_name`, the original file name) in the database, then
in the R2 dashboard open the files bucket and download that object.

## Recovery

- **Database restored to an earlier point:** nothing to do; every file it points at is still in R2.
  Exception: a restore point from before the 2026-10-14 backfill (dumps until about 2026-10-21) still
  has the files in the old columns and no keys. Before the drop migration runs on it, run the backfill
  from git history (`src/storage/move-files-to-r2.ts` at backend `1d5cd59`) against it.
- **Files bucket lost:** the backup bucket holds a copy under `files/<same keys>`. Copy it back with the
  AWS CLI as in [backup.md](../database/backup.md), for example
  `aws s3 sync s3://<backup bucket>/files ./files` then `aws s3 sync ./files s3://<files bucket>`, each
  with `--endpoint-url` and a token that can read or write that bucket. Files added after the last nightly
  copy are lost.
