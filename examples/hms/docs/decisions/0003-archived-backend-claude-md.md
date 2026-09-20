# 0003 — Archived: the original `backend/CLAUDE.md`

**Status:** Historical archive. **Do NOT follow this document.**
**Date archived:** 2026-09-21
**Superseded by:** [0001 — Org tenancy, not hospital; no RBAC/RLS in V1](0001-org-tenancy-not-hospital-no-rbac.md)

## Why this is archived

The original `backend/CLAUDE.md` (777 lines) described an **aspirational** architecture that the
shipped code **never implemented** and, in key places, deliberately moved away from. Trusting it
misleads future sessions. It is preserved here only for provenance — to explain *why* certain
words (RBAC, `hospital_id`, RLS, `X-Hospital-Id`) may appear in old commits, comments, or the
roadmap, and to record what was consciously dropped.

**What it claimed vs. what the code actually does** (verified 2026-09-21):

| Old CLAUDE.md said | Reality in code |
|---|---|
| `hospital_id` tenancy, `hospitals` + `hospital_memberships` tables, `X-Hospital-Id` header | **`organization_id`** tenancy, `organizations` + `organization_access`, **`X-Org-Id`** header. Migration `20260918190000_organization_access` dropped the hospital tables. |
| Full RBAC: 7 fixed roles, `roles`/`permissions`/`role_permissions`/`membership_roles` tables, permission strings, `PermissionsGuard` | **No roles, no permissions.** Access is ACTIVE-or-not (`OrganizationAccess.status`). |
| PostgreSQL RLS with `SET LOCAL app.hospital_id`, non-owner runtime role | **No RLS.** Isolation is application-level: every service query filters by `organizationId`. |
| ~20 tables (encounters, prescriptions, lab, billing, invitations, departments, medicines…) | **8 models**: PlatformUser, Organization, OrganizationAccess, Specialization, Doctor, Patient, Appointment (+ enums). |
| Docker for local dev; Clerk webhook route | **No Docker, no webhook.** Local Postgres via `psql`; user provisioned lazily on first `/me`. |
| References `CLAUDE_AUTH_MULTI_TENANT_HMS.md` | That file **does not exist** in the repo. |

## What was still correct and has been carried forward

These principles from the old doc **matched the code** and now live in the root `CLAUDE.md` / `docs/`:

- Clerk for identity/sessions only; verify the Clerk session token on every request; never build custom auth.
- Clerk `user_id` (`clerk_user_id`) is the identity — never email.
- Tenant `organization_id` (was `hospital_id`) is **server-derived**, never trusted from the request body.
- `X-Org-Id` only *selects*; it never *grants*. No silent fallback tenant.
- ValidationPipe with `whitelist` + `forbidNonWhitelisted`; reject client-supplied `organization_id`/`created_by`.
- Modular monolith; thin controllers, logic in services; `controller`/`service`/`dto`/`module` per feature.
- Keep it simple; reuse before creating; add infra (Redis/S3/pgvector/OpenAI) only when a feature needs it.
- No PHI or secrets in logs.

## Verbatim archive

The complete, byte-exact original is preserved at:

**[`archive/backend-CLAUDE.md.orig`](archive/backend-CLAUDE.md.orig)** (774 lines)

It is kept **outside the routed knowledge base** (skills and `hms-context` never load the `archive/`
folder) so the stale content is preserved for provenance without ever re-entering working context —
which is exactly what this AI-engineering setup exists to prevent. The "claimed vs. reality" table
above is the summary a future reader actually needs; the `.orig` file is the exact record.
