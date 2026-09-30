# 0006 — Rate limiting: per user, in memory, on the email and PDF routes only

**Status:** Accepted (2026-09-30, security audit SEC-005, backend#33).

## Context

Rate limiting was deferred infra ("add only when a feature needs it"). Two kinds of route now need it:

- `POST /hms/organization/invitations` and `POST …/invitations/:id/resend` each send an email through
  Clerk, to any address the caller types.
- `GET /hms/patient/outpatients/:id/prescription` and `POST /hms/organization/report-layouts/:type/preview`
  render a PDF on **one Chrome worker shared by every organization** (`ReportsService`), so one
  tenant's burst slows every other tenant's PDFs.

## Decision

- `@nestjs/throttler` with its default **in-memory** store. No Redis.
- **Opt-in per route** with `@UserThrottle(limit)` (`backend/src/common/user-throttle.ts`); there is no
  global throttler guard. Invite and resend: 10 a minute. Prescription PDF and preview: 30 a minute.
- The counter is keyed on the **Clerk user id**, not the IP: a hospital's staff share one address, and
  every route is behind `ClerkAuthGuard` anyway. Each route has its own counter.
- Over the limit → **429** (with `Retry-After`). A rejected call (400/404) still counts.

## Consequences

- The limit is per backend process. With more than one instance each keeps its own count, so moving
  past a single instance means a shared store (Redis) — that is the extension point.
- A restart clears the counters.
- A new expensive or email-sending route should take `@UserThrottle` too; nothing enforces that.
- The e2e specs share these counters per test user within a file (`test/rate-limit.e2e-spec.ts` uses
  its own users for that reason).
