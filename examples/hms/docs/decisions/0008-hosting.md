# 0008 — Hosting: Vercel + Railway + Neon, not AWS

**Status:** Accepted (2026-10-07, backend#24). Records the production setup shipped in backend#37–#39
and webapp#22–#24/#27; both live hosts answered on 2026-10-07.

## Context

The original V1 plan hosted everything on AWS: ECS Fargate or App Runner, RDS Postgres, Secrets Manager
and a GitHub Actions deploy. For a small team that is a lot to set up and keep running, and it costs
money from day one. What production needs is narrow:

- a Next.js webapp, with each organization on its own hostname (`{slug}.<root domain>`);
- a NestJS API that renders prescription PDFs with Chrome (jsreport + puppeteer), so it must run as a
  container with Chrome's system libraries;
- a Postgres database the API reaches with plain `RDB_*` settings and runs Prisma migrations against;
- a production Clerk instance.

## Decision

Managed platforms, one per piece:

- **Webapp → Vercel** (Hobby plan, team `appzadhq-1318`, project `webapp`), at `appzad.com` + `*.appzad.com`
  (sign-in at `login.appzad.com`, each organization at `{slug}.appzad.com`).
  `webapp/.github/workflows/deploy.yml` deploys every push to `main` with the Vercel CLI (Hobby has no
  Git integration for a private GitHub organization), then smoke-checks `/sign-in`. Production env vars
  live in Vercel (`webapp/.env.example` lists them).
- **Backend → Railway**, built from `backend/Dockerfile` (Node 24 slim + Chrome's libraries + fonts,
  runs as `node`), region Singapore, custom domain `api.appzad.com`. Health check `/api/v1/health`;
  `npx prisma migrate deploy` is the pre-deploy command, so migrations (including the SQL-only partial
  unique index) run before each release. Variables: "Production variables" in `backend/README.md`.
- **Database → Neon Postgres**, region Singapore, the direct (unpooled) host with `RDB_SSLMODE=require`.
- **Auth → a Clerk production instance** (primary domain `appzad.com`), invite-only, email-code sign-in.
- **DNS → GoDaddy**, with the records each service asks for.
- **Secrets** are typed by a person into the Railway and Vercel dashboards. `.env` files are gitignored;
  GitHub holds only the three Vercel deploy secrets.

The step-by-step runbook (create Neon → Railway → Clerk → DNS, bootstrap the first organization) is in
`backend/README.md`; this record is the why, not the how.

## Consequences

- **One backend instance.** The rate-limit counters are in memory (decision 0006); scaling out needs a
  shared store first.
- **The image is large** because of Chrome, and PDF rendering shares that one container.
- **Backups:** Neon's point-in-time restore (6 hours on the Free plan, no scheduled snapshots) plus a
  nightly encrypted `pg_dump` to Cloudflare R2 kept 7 days (backend#52,
  [../database/backup.md](../database/backup.md)). Railway's volume backups can't reach Neon, need Railway
  Pro, and keep daily backups only 6 days. On Neon's paid plan, add its 7-day history and daily snapshots
  and keep the dump as the off-site copy.
- **No uptime alerting yet.** Railway and Vercel email about failed deploys, but nobody is paged when
  the live site goes down. Follow-up: a monitor on `https://api.appzad.com/api/v1/health` and the
  webapp's `/sign-in`, with a named person.
- **Vercel Hobby is for non-commercial use** under Vercel's terms. Move the webapp to a paid plan
  before charging hospitals.
- **Plans for real data** (checked 2026-10-14): Vercel Pro, Railway Pro and Neon Launch are needed before
  the first real hospital (Neon Free's 100 CU-hours can suspend the database mid-month). Capacity, cost
  and the go-live checklist: [../operations/hosting-capacity.md](../operations/hosting-capacity.md).
- Leaving AWS behind is cheap to undo: the backend is a plain container and the database is plain
  Postgres reached through `RDB_*`, so moving either is a redeploy plus a dump/restore.
- The V1 release gate (production run-through and tenant-isolation checks) is in
  `roadmap/hms-v1/ROADMAP.md`.
