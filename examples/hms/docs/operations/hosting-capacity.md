# Hosting capacity, plans and cost (production)

Checked 2026-10-14, before accepting real hospital data. The plan choices are in
[../decisions/0008-hosting.md](../decisions/0008-hosting.md); this page covers whether those plans are
**allowed**, whether they **hold up** at year-1 scale, and what they **cost**. Prices and terms change, so
re-check the sources (end of page) before acting on them.

**Verdict: not ready for real hospital data on today's plans.** Vercel Hobby rules out commercial use,
and Neon Free can suspend the database for the rest of the month. Four plan upgrades and the checklist
below fix this, for about **$50–60/month (₹4.5–5.5k)** at 10–25 hospitals.

## Plans: today vs. needed

| Service | Today | Commercial use on today's plan | What breaks with real data | Needed |
|---|---|---|---|---|
| Vercel (`webapp`, `website`) | Hobby | **No.** Hobby is "non-commercial personal use only". Advertising a service (the website) or charging hospitals (the app) both count as commercial. | No extra usage can be bought; runtime logs kept 1 h | **Pro**, $20/mo for one developer seat with $20 usage credit. One team covers both projects. |
| Railway (API) | Hobby, $5/mo | **Unclear.** The docs describe Hobby as for "personal projects" and Pro as for "shipping to production". Community threads quote an old non-commercial clause. | One instance (fine, see capacity); no SLA on any self-serve plan | **Pro**, $20/mo per workspace with $20 usage credit |
| Neon (Postgres) | Free | Yes | **100 CU-hours a month.** At 0.25 CU, a database active 15 h a day uses 112 CU-h, and compute **suspends until the month ends**. Also: 1 GB storage, 6 h restore window, always scales to zero. | **Launch**: $0.106/CU-h, $0.35/GB-month, no minimum, up to 7-day history |
| Clerk (auth) | Hobby | Yes | 50,000 retained users a month. Only staff sign in, so we expect about 175 at 25 hospitals. Clerk branding stays. | Hobby is enough. Pro ($25/mo) only to remove branding. |
| Cloudflare R2 (backups, files) | Free tier | Yes | 10 GB-month free, then $0.015/GB; downloads free | Free tier is enough |
| Resend (website contact form) | Free | Yes | 3,000 emails a month (`website/.env.example`) | Free plan is enough |
| GoDaddy (DNS, domain) | Domain | Yes | — | Renew the domain yearly; turn on auto-renew |

**Clerk's "20 members" limit doesn't apply to us.** It caps Clerk *Organizations*, a Clerk feature HMS
doesn't use. Our tenancy is our own `OrganizationAccess`, and the backend only calls Clerk's
`invitations` API.

## Live usage (dashboards, read 2026-10-14)

| Service | What the dashboard shows |
|---|---|
| Neon, project `appzad-prod` (org "Appzad") | **Free plan**, Singapore, Postgres 18, one branch `production`, history 6 h, autoscaling **0.25 ↔ 2 CU**. Since Oct 1: **5.21 CU-h** compute, **0.04 GB** storage, 0 GB history, 0.07 GB network transfer. Last active 15 h before the read. |
| Railway | Not read: not signed in on the browser used. Read the Usage page and the API service's Metrics tab (RAM) by hand. |
| Vercel, team `appzadhq-1318` | Not read: the browser's Vercel login isn't on the team. The CLI confirmed the team and its `webapp` and `website` production deploys (Hobby, per 0008). |

5.2 CU-h in two weeks with almost no traffic shows scale-to-zero is working. Real use will drive this
figure, not idle time. On Launch, **cap autoscaling at 1 CU**: the current 2 CU maximum would cost 8×
the 0.25 CU rate during any busy spell.

## Measured inputs

**Storage per visit.** Production is nearly empty: the 2026-10-13 dump was 1.1 MB compressed. So one
hospital-year at 100 OPD visits a day was built in temp tables (`CREATE TEMP TABLE … (LIKE … INCLUDING
ALL)`) in the local database. Each visit had a 4-medicine prescription plus vitals; about 30% of visits
were new patients.

| Table | Rows | Size incl. indexes | Per row |
|---|---|---|---|
| `outpatients` | 36,500 | 62.2 MB | 1.8 KB |
| `appointments` | 36,500 | 11.3 MB | 0.3 KB |
| `patients` | 11,000 | 3.8 MB | 0.4 KB |
| **One hospital-year** | | **≈ 77 MB** | **≈ 2.2 KB per visit** |

Report-layout images (up to 1.3 MB), doctor signatures (up to 225 KB each) and support attachments (up
to 2 MB each) are stored in R2, not in the database ([file storage](file-storage.md), backend#107), so
they no longer count towards Neon's storage or transfer.

The plan allows about 4 MB per organization for these. To re-run the measurement against production, use
the read-only `backup_reader` role:

```sql
select relname, n_live_tup, pg_size_pretty(pg_total_relation_size(relid))
from pg_stat_user_tables order by pg_total_relation_size(relid) desc;
select pg_size_pretty(pg_database_size(current_database()));
```

**PDF rendering** used the API's own jsreport setup (`chrome-pool`, 1 worker,
`backend/src/reports/reports.service.ts`) on a laptop:
- the first render, including the Chrome start, took 1.7 s;
- after that each render took 0.16 s (median);
- 20 concurrent renders finished in 1.8 s.

That is about 375 PDFs a minute, or about 120 a minute if Railway's vCPU is 3× slower. A busy hospital
prints a few a minute. Memory measured on macOS (about 1.9 GB including Chrome's processes) overstates
Linux, so budget **1 GB RAM** and read the real figure from Railway's Metrics tab after the upgrade.

**No polling.** The webapp doesn't poll the API (no `refetchInterval`), so the database is only awake
while staff are using the app, plus the nightly backup.

## Capacity: what breaks first

| Hospitals (100 OPD/day each) | DB after one year | Neon compute | API |
|---|---|---|---|
| 1–5 (pilot) | < 0.4 GB | 8–15 active h/day uses 60–112 CU-h, **over Neon Free's 100 at about 13 h/day** | Fine |
| 10 | 0.8 GB (1.2 GB at 150 OPD/day), **over Neon Free's 1 GB** | Launch, about 15 h/day at 0.25 CU: about $12 | Fine |
| 25 | 2.0–2.9 GB | Launch, close to always on at 0.25 CU: about $19 | Fine |
| 100 (future) | 8–12 GB | 0.5 CU always on: about $39 | Still one instance. More replicas first need the rate-limit counters in a shared store (decision 0006). |

The limits are hit in this order:
1. **Neon Free compute**, already at the first busy pilot.
2. **Neon Free storage**, at about 10 hospitals.
3. At about 100 hospitals, the single API instance. This is a matter of resilience more than load: one
   container is a single point of failure.

PDFs, Vercel and Clerk are nowhere near their limits at year-1 scale. Backup dumps, at about 25% of the
database size (an assumption) × 7 days, stay inside R2's free 10 GB until about 100 hospitals; past that
they cost cents.

## Monthly cost

At ₹88 to the dollar. Usage figures are estimates; Railway's figure assumes about 1 GB RAM and light
CPU, which fits inside Pro's $20 credit.

| Scenario | Vercel | Railway | Neon | Clerk | R2 / Resend | **Total** | Per hospital |
|---|---|---|---|---|---|---|---|
| Today (no real data) | $0 | $5 + usage above $5 | $0 | $0 | $0 | **≈ $5–10** | — |
| 10 hospitals | $20 | $20 | ≈ $12 | $0 | $0 | **≈ $52 (₹4,600)** | ≈ $5.2 (₹460) |
| 25 hospitals | $20 | $20 | ≈ $20 | $0 | $0 | **≈ $60 (₹5,300)** | ≈ $2.4 (₹210) |
| 100 hospitals | $20 | ≈ $35 (2 GB, a little more CPU) | ≈ $46 (0.5 CU, 8 GB, snapshots) | $25 (Pro, no branding) | ≈ $0 | **≈ $126 (₹11,100)** | ≈ $1.3 (₹110) |

Domain renewal is extra, once a year. Infrastructure is a small share of any realistic per-hospital
price; the pricing blocker can treat it as about ₹500 a month per hospital at the low end.

## Data protection (input for the legal review, not legal advice)

- **Where patient data lives:**
  - Neon (Singapore), stored.
  - Railway (Singapore), processed in memory only, never stored.
  - R2 (Asia-Pacific): the nightly dumps, encrypted (R2 never sees them in plaintext), and the
    report images, doctor signatures and support attachments, stored as uploaded (private bucket,
    encrypted at rest by R2, the same protection Neon gives the database).
- **Where it doesn't:**
  - Clerk holds staff emails and names only.
  - Vercel serves pages only. The browser calls `api.appzad.com` directly (`webapp/lib/api.ts`), and the
    webapp has no server actions or API routes that touch patient data.
- **DPDP Act 2023.** The Rules were notified in November 2025, with full compliance due about May 2027
  (the government has said it may shorten this).
  - Transfers abroad are allowed unless the government restricts a country; Singapore isn't restricted.
  - The hospital is the *data fiduciary* and Appzad is its *processor*, so each hospital needs a written
    processing agreement with us.
- **Vendor DPAs to accept or sign:**
  - [Neon](https://neon.com/dpa) and [Clerk](https://clerk.com/legal/dpa) are part of their terms.
  - [Vercel](https://vercel.com/legal/dpa) applies on Pro or Enterprise.
  - [Railway](https://railway.com/legal/dpa) is a fixed, standard document. Its exhibit lists **no
    health-data category**, and a health-data BAA is Enterprise-only. Raise this in the legal review:
    Railway only processes the data in memory, but it still sees it.

## Before the first real hospital

| # | Action | Who | Kind |
|---|---|---|---|
| 1 | Upgrade Vercel team `appzadhq-1318` to Pro (covers `webapp` and `website`) | Owner | Dashboard |
| 2 | Upgrade Railway to Pro; set its usage limit or alert | Owner | Dashboard |
| 3 | Move Neon to Launch: 7-day history, daily snapshot ([../database/backup.md](../database/backup.md)), autoscale 0.25–1 CU, scale-to-zero on for now; set a spend alert | Owner | Dashboard |
| 4 | Turn on GoDaddy auto-renew for `appzad.com` | Owner | Dashboard |
| 5 | Add an uptime monitor on `https://api.appzad.com/api/v1/health` and `https://login.appzad.com/sign-in`, alerting a named person | Owner | Dashboard |
| 6 | Rotate the Clerk secret that was committed to git history ([../progress/state.md](../progress/state.md)) | Owner | Dashboard |
| 7 | Store the backup `age` key in the password manager with a second holder, record both names in `backup.md`, then delete the local copy. `backend/appzad-backup.key` is ignored only by a local `.git/info/exclude`. | Owner | Manual |
| 8 | Accept the vendor DPAs; get a hospital processing agreement through the legal review | Owner + counsel | Legal |
| 9 | Run the V1 release gate on production (`roadmap/hms-v1/ROADMAP.md`) | Team | Manual |
| 10 | After a month of real use, re-read Neon CU-hours and storage, Railway RAM and Vercel usage, and update this page | Team | Review |

## Sources (fetched 2026-10-14)

- Vercel: [fair-use guidelines and commercial usage](https://vercel.com/docs/limits/fair-use-guidelines),
  [pricing](https://vercel.com/pricing)
- Railway: [pricing](https://railway.com/pricing), [plans](https://docs.railway.com/reference/pricing/plans),
  [terms](https://railway.com/legal/terms), [DPA](https://railway.com/legal/dpa),
  [community thread on commercial use](https://station.railway.com/questions/terms-of-service-only-non-commercial-us-8302c41c),
  [health data under the standard DPA](https://station.railway.com/questions/does-railway-s-standard-dpa-allow-proces-94437f26)
- Neon: [pricing](https://neon.com/pricing), [DPA](https://neon.com/dpa)
- Clerk: [pricing](https://clerk.com/pricing), [DPA](https://clerk.com/legal/dpa)
- Cloudflare R2: [pricing](https://developers.cloudflare.com/r2/pricing/)
- DPDP: [Rules timeline (Taxmann)](https://www.taxmann.com/post/blog/analysis-indias-dpdp-act-and-rules/),
  [cross-border transfers (Taxmann)](https://www.taxmann.com/post/blog/cross-border-data-transfers-under-the-dpdp-act/)
