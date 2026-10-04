# 0007 — Two org-scoped roles for staff access

**Status:** Accepted. Shipped in backend#31/#32 and webapp#19/#20 (2026-09-29). **Amends
[0001](0001-org-tenancy-not-hospital-no-rbac.md)** point 2 ("no roles").

Recorded 2026-10-01 from the code and the PRs. The code cites this decision as
`docs/decisions/0004-org-scoped-roles-staff-access.md`, which was never written (0004 is the patient
model), so it is filed here as 0007.

## Decision

1. `OrganizationAccess.role` ∈ {`SUPER_ADMIN`, `ADMIN`}, default `ADMIN`. The role is **org-scoped**: the
   same user can be `ADMIN` in one org and `SUPER_ADMIN` in another. `OrganizationInvitation` carries the
   role it will grant.
2. **Every member is an admin.** There is no lower role. Every invitation, and every org's creator, gets
   `ADMIN`. `SUPER_ADMIN` is granted only by a direct database operation (backend README, "Bootstrapping
   the first organization"), never through the API or UI.
3. What the roles gate, and nothing else:
   - **Staff access** (`hms/organization/members`, `hms/organization/invitations`): `OrgAdminGuard`
     runs after `OrgAccessGuard`. Everyone passes today; it is the seam a future non-admin role plugs
     into.
   - **Creating an organization** (`POST /orgs`): the caller needs an ACTIVE `SUPER_ADMIN` row in any
     org, so a global capability hangs off an org-scoped role. The webapp shows *Create organization*
     only while viewing an org where the user is `SUPER_ADMIN`.
   - **Removal:** a `SUPER_ADMIN` member cannot be removed through the API.
4. Every other route still asks only "ACTIVE or not". No permission strings or tables, no generic
   `RolesGuard`, no RLS.

## Why (as stated in the PRs and code)

- Staff access was V1 build-order item 6: an org has to be usable by more than the user who created it,
  so someone must be able to invite and remove members.
- backend#31 names this as crossing the V1 "no RBAC" boundary **at the `OrganizationAccess` seam 0001
  reserved for it**: a `role` column plus a guard in front of the existing query scoping, with no
  service logic changed.
- Restricting org creation to `SUPER_ADMIN` is recorded in `orgs.service.ts` as a product decision. The
  first org and its `SUPER_ADMIN` are bootstrapped in SQL for production (backend#39).

## Consequences

- Adding another role, a permission check on the clinical/admin routes, or a permission system is still
  a **new-version decision**, not a bug fix.
- Identity is the Clerk user id, but one person can hold more than one `PlatformUser` row. The member list
  and the self/creator removal checks therefore group rows by the **stored** email, which is not re-synced
  from Clerk. The invite flow asks Clerk who holds the address now (SEC-004, backend#34).
- The dashboard's collections are visible to every member. Hiding them needs a non-admin role first.
