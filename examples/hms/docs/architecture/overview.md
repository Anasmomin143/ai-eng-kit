# Architecture overview

Two independent repos under `HMS/`, plus a planning repo. They talk over REST.

```
Browser
  │  Clerk session (cookie)
  ▼
webapp  (Next.js 16, App Router)          ── repo: webapp/
  │  calls the backend from the browser (useApi / useOrgApi; CORS allow-list)
  │  Authorization: Bearer <clerk token>   (always; getToken() per request)
  │  X-Org-Id: <organization uuid>         (org-scoped calls only)
  ▼
backend (NestJS 12 REST, prefix /api/v1)  ── repo: backend/
  │  ClerkAuthGuard (global) → OrgAccessGuard (per-controller) [→ OrgAdminGuard] → controller → service
  ▼
PostgreSQL (Prisma 7)
```

- **Not a monorepo.** `backend/` and `webapp/` are separate git repos (remotes `appzad-org/backend`,
  `appzad-org/webapp`). `roadmap/` is a third repo of plans. `HMS/` itself is just a container dir.
- **Product name:** "Appzad" (packages `appzad-backend`, `appzad-webapp`).

## Backend request pipeline

1. **`ClerkAuthGuard`** — registered **globally** (`APP_GUARD` in `backend/src/app.module.ts`). Every
   route requires `Authorization: Bearer <clerk token>`; verifies it with `@clerk/backend`
   `verifyToken`, rejects `pending` sessions, sets `req.auth.clerkUserId`. The only bypass is
   `@Public()`, used only by `GET /api/v1/health` (no data, no DB). File: `backend/src/auth/clerk-auth.guard.ts`.
2. **`OrgAccessGuard`** — **opt-in per controller** via `@UseGuards(OrgAccessGuard)` (so `/me` and
   `/orgs` stay reachable without an org). Reads `X-Org-Id`, resolves the platform user, checks
   `organizationAccess` for `status === 'ACTIVE'`, sets `req.org` (`id`, `userId`, `role`). File: `backend/src/orgs/org-access.guard.ts`.
   The staff-access controllers chain **`OrgAdminGuard`** after it (role `ADMIN`/`SUPER_ADMIN`; see
   [../decisions/0007-org-scoped-roles-staff-access.md](../decisions/0007-org-scoped-roles-staff-access.md)).
3. **Controller** (thin) → **Service** (all logic; Prisma; every query filtered by `organizationId`).

There is **no RLS** — tenant isolation is application-level only. See
[../decisions/0001-org-tenancy-not-hospital-no-rbac.md](../decisions/0001-org-tenancy-not-hospital-no-rbac.md).

## What is global / cross-cutting (backend)

- Global `ValidationPipe` (`backend/src/common/validation.ts`): `whitelist`, `forbidNonWhitelisted`,
  `transform`. Unknown body fields → 400.
- CORS allows only the `CLERK_AUTHORIZED_PARTIES` origins (`backend/src/main.ts`). An entry may start
  its host with `*.` to match any one-label org subdomain (`src/common/origins.ts`). `ClerkAuthGuard`
  checks the token's `azp` against the same list, because Clerk's own check is exact-match. The first
  entry must be the bare root origin (invitation links go to its `/home`). Org slugs are 3–60
  characters and can't use reserved hostnames such as `www`, `api` or `app` (`src/orgs/orgs.dto.ts`).
- One global exception filter, `SafeExceptionFilter` (`backend/src/common/safe-exception.filter.ts`):
  non-HTTP errors become a plain 500 and are logged as class, code and stack only, never the message,
  which can hold PHI. HTTP exceptions pass through unchanged.
- `@UserThrottle(n)` rate-limits four routes per user (in memory); see
  [../decisions/0006-rate-limit-email-and-pdf-routes.md](../decisions/0006-rate-limit-email-and-pdf-routes.md).
- `helmet()` in `backend/src/main.ts` sets the standard security headers (HSTS, nosniff, no framing,
  no `X-Powered-By`) on every response.
- **No** Swagger or interceptors. Errors are thrown as Nest built-in HTTP exceptions.
- Deployable as a container (`backend/Dockerfile`); the production runbook is in `backend/README.md`.
- Env loaded via `process.loadEnvFile()` in `backend/src/main.ts` (no `@nestjs/config`); the app
  refuses to start if required vars are missing.

## Frontend shape (webapp)

Built on the **Cruip Mosaic** template. The **HMS product lives only in `app/(hms)/`,
`components/hms/`, and `lib/`** — everything else is untouched demo code. Auth gating is in
**`proxy.ts`** (Next 16's renamed middleware). Details:
[../frontend/conventions.md](../frontend/conventions.md).

## Not built yet

See [../progress/state.md](../progress/state.md). It's the one list of what is built and what isn't.
