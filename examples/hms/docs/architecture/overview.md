# Architecture overview

Two independent repos under `HMS/`, plus a planning repo. They talk over REST.

```
Browser
  │  Clerk session (cookie)
  ▼
webapp  (Next.js 16, App Router)          ── repo: webapp/
  │  Server Components read · Server Actions mutate
  │  Authorization: Bearer <clerk token>   (always, added server-side)
  │  X-Org-Id: <organization uuid>         (org-scoped calls only)
  ▼
backend (NestJS 12 REST, prefix /api/v1)  ── repo: backend/
  │  ClerkAuthGuard (global) → OrgAccessGuard (per-controller) → controller → service
  ▼
PostgreSQL (Prisma 7)
```

- **Not a monorepo.** `backend/` and `webapp/` are separate git repos (remotes `appzad-org/backend`,
  `appzad-org/webapp`). `roadmap/` is a third repo of plans. `HMS/` itself is just a container dir.
- **Product name:** "Appzad" (packages `appzad-backend`, `appzad-webapp`).

## Backend request pipeline

1. **`ClerkAuthGuard`** — registered **globally** (`APP_GUARD` in `backend/src/app.module.ts`). Every
   route requires `Authorization: Bearer <clerk token>`; verifies it with `@clerk/backend`
   `verifyToken`, rejects `pending` sessions, sets `req.auth.clerkUserId`. There is **no `@Public()`
   bypass** — even the scaffold `GET /api/v1` needs a token. File: `backend/src/auth/clerk-auth.guard.ts`.
2. **`OrgAccessGuard`** — **opt-in per controller** via `@UseGuards(OrgAccessGuard)` (so `/me` and
   `/orgs` stay reachable without an org). Reads `X-Org-Id`, resolves the platform user, checks
   `organizationAccess` for `status === 'ACTIVE'`, sets `req.org.id`. File: `backend/src/orgs/org-access.guard.ts`.
3. **Controller** (thin) → **Service** (all logic; Prisma; every query filtered by `organizationId`).

There is **no RLS** — tenant isolation is application-level only. See
[../decisions/0001-org-tenancy-not-hospital-no-rbac.md](../decisions/0001-org-tenancy-not-hospital-no-rbac.md).

## What is global / cross-cutting (backend)

- Global `ValidationPipe` (`backend/src/common/validation.ts`): `whitelist`, `forbidNonWhitelisted`,
  `transform`. Unknown body fields → 400.
- **No** Swagger, CORS, Helmet, interceptors, or exception filters. Errors are thrown as Nest
  built-in HTTP exceptions.
- Env loaded via `process.loadEnvFile()` in `backend/src/main.ts` (no `@nestjs/config`); the app
  refuses to start if required vars are missing.

## Frontend shape (webapp)

Built on the **Cruip Mosaic** template. The **HMS product lives only in `app/(hms)/`,
`components/hms/`, and `lib/`** — everything else is untouched demo code. Auth gating is in
**`proxy.ts`** (Next 16's renamed middleware). Details:
[../frontend/conventions.md](../frontend/conventions.md).

## Not built yet (V1 scope still open)

No standalone patients module, no dashboard/stats endpoints, no doctor-schedule editor beyond slots,
no RLS, no webapp test framework. See [../progress/state.md](../progress/state.md).
