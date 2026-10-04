# 0001 — Organization tenancy (not "hospital"); no RBAC and no RLS in V1

**Status:** Accepted, and reflects the shipped code as of 2026-09-21. **Point 2 is amended by
[0007](0007-org-scoped-roles-staff-access.md)** (2026-09-29): `OrganizationAccess` now has two
org-scoped admin roles, added at the seam described below. Points 1 and 3 stand.

## Decision

1. The tenant is an **`Organization`** (an organization *is* a hospital). The tenant identifier is
   **`organizationId`**, selected per-request via the **`X-Org-Id`** header.
2. **No RBAC in V1.** There are no roles and no permissions. The only access question is whether the
   user has `OrganizationAccess.status === 'ACTIVE'` for the org.
3. **No RLS in V1.** Tenant isolation is enforced in the application: every service query filters by
   `organizationId`. (Defense-in-depth: the `OrgAccessGuard` gates access, and each query re-filters.)

## Why this differs from the roadmap and the old backend/CLAUDE.md

The `roadmap/hms-v1/*` docs and the original `backend/CLAUDE.md` described `hospitalId` tenancy, a
7-role RBAC model with permission strings, and PostgreSQL RLS. **The code deliberately moved away
from that.** Git history:

- backend PR #5 `33dc127` — *"Organizations: replace hospital tenancy with user-organization access"*
- webapp PR #4 `95e0cd3` — *"select an organization and scope pages to it"*
- migration `20260918190000_organization_access` — renamed `hospital_id → organization_id` on every
  tenant table and **dropped** `hospitals`, `hospital_memberships`, and the `HospitalStatus` enum.

This matches the task's V1 boundary: **V1 is hospital-side management within one app; it does NOT
require role-based access control.**

## Evidence (files)

- Tenancy guard: `backend/src/orgs/org-access.guard.ts` (reads `x-org-id`, checks `organizationAccess`).
- Auth guard: `backend/src/auth/clerk-auth.guard.ts` (global; sets `req.auth.clerkUserId`).
- Schema: `backend/prisma/schema.prisma` — `Organization`, `OrganizationAccess` (unique `[userId, organizationId]`), no role/permission models.
- Frontend: `webapp/lib/org.ts` (slug→id resolution), `webapp/lib/api.ts` (`X-Org-Id`).

## Extensibility (how RBAC could arrive later without re-architecting)

`OrganizationAccess` is the seam. A future version can add a `role` column there and insert a
`RolesGuard`/`PermissionsGuard` **before** the existing query-level scoping — no business logic in
services needs to change. Do **not** introduce any of this in V1. Any request to add roles,
permissions, or RLS is a **new-version scope decision**, not a bug fix.

## Consequences

- Every backend service query MUST include `organizationId` (there is no DB safety net). Omitting it
  is a tenant-isolation bug. See [../api/conventions.md](../api/conventions.md).
- Cross-org access returns **404** (record filtered out), unknown/removed access returns **403**,
  missing header returns **400 `organization_required`**. These are deliberate; 403 is identical for
  "org doesn't exist" and "not your org" so existence never leaks.
