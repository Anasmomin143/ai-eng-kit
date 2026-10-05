# Feature: Staff access (Users & Access)

Who can use an organization: list its members, invite by email, remove access, and resend or revoke
pending invitations. Roles are the two org-scoped ones from
[../decisions/0007-org-scoped-roles-staff-access.md](../decisions/0007-org-scoped-roles-staff-access.md).

## Behavior

- **Invite** takes only an `email`, and the role is always `ADMIN`. The backend asks Clerk which
  account holds the address **now** (verified emails only) and never matches the email stored on first
  sign-in:
  - that account is already an HMS user → access is granted at once (`kind: "member"`), no email;
  - otherwise → an HMS `OrganizationInvitation` plus a Clerk invitation email that redirects to `/home`
    (`kind: "invitation"`). If the Clerk call fails, the HMS row is deleted again.
- **Activation:** there is no Clerk webhook. When a new user's `PlatformUser` row is first created
  (`UsersService.findOrCreate`, via `/me` or any guarded call), pending invitations for their email are
  turned into `OrganizationAccess` rows and marked `ACCEPTED`.
- **One pending invitation per (org, email)**: a partial unique index on
  `(organization_id, lower(email)) WHERE status = 'PENDING'`, which exists only in migration
  `20260928192937_staff_access_management`. A duplicate returns `409` with `message: { email }`.
- **Remove** sets `status: REMOVED` and never deletes the user or their records. It is blocked (`403`)
  for a `SUPER_ADMIN`, for the caller themselves, and for the org's creator (the one access row with no
  `created_by`). It returns `409` if no active administrator would be left. Self-checks and removal
  match rows **by stored email**, because one person can hold several `PlatformUser` rows. Removal
  takes all of them.
- **Members list** shows one row per person (grouped by email), unpaginated.
- **Org creation** (`POST /orgs`) needs an ACTIVE `SUPER_ADMIN` row somewhere. The creator gets `ADMIN`.
  A user with no orgs sees **No Organization Access** on `/home` instead of a create form.
- **Rate limit:** invite and resend allow 10 calls a minute per user, then `429`
  ([../decisions/0006-rate-limit-email-and-pdf-routes.md](../decisions/0006-rate-limit-email-and-pdf-routes.md)).

## Where the code is

**Backend:** `backend/src/staff-access/` (`MembersController` @ `hms/organization/members`,
`InvitationsController` @ `hms/organization/invitations`, both `@UseGuards(OrgAccessGuard,
OrgAdminGuard)`; `staff-access.service.ts`; `InviteDto`). Also `src/orgs/org-admin.guard.ts`,
`src/orgs/org-access.guard.ts` (puts `role` on `req.org`), `src/orgs/orgs.service.ts` (the create gate,
`role` in `GET /orgs`), and `src/users/users.service.ts` (`activatePendingInvitations`). Endpoint
details are in `backend/README.md`.

**Frontend:** `webapp/app/(hms)/(shell)/org/[slug]/staff/` (`page.tsx`, `staff-list.tsx` with the
members and invitations table and row actions, `invite-modal.tsx`, `actions.ts`); that `page.tsx` only redirects, and
`settings/users/page.tsx` renders the list. The Settings sidebar's *Users & Access* links to it. The profile dropdown's *Create organization* is in
`components/hms/profile-dropdown.tsx`, and the zero-org page is `app/(hms)/home/home-redirect.tsx`.

**Tests:** `backend/test/staff-access.e2e-spec.ts` (invite paths, Clerk mocked; removal guards;
tenant isolation), `test/orgs.e2e-spec.ts` (the create gate), `test/rate-limit.e2e-spec.ts`. Webapp:
`components/hms/profile-dropdown.test.tsx` covers the switcher and the create link. The staff page
itself has no component test.
