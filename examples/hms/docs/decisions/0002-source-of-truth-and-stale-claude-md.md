# 0002 — Source-of-truth hierarchy; stale docs are not trusted

**Status:** Accepted.

## Decision

When sources conflict, trust them in this order (highest wins):

```
1. Actual source code
2. Database schema + migrations   (prisma/schema.prisma, prisma/migrations/*)
3. Tests                          (backend/test/*.e2e-spec.ts)
4. Repo READMEs                   (backend/README.md, webapp/README.md — currently accurate)
5. docs/ in this system          (this knowledge base — decisions + conventions)
6. roadmap/                       (plans; may be ahead of or behind the code)
7. Historical/archived notes      (docs/decisions/archive/* — never authoritative)
```

If a `docs/` file disagrees with the code, the code wins: inspect the implementation, determine
current behavior, update the stale doc, and note the discrepancy in the response.

## Known stale sources (do not follow blindly)

- **`backend/CLAUDE.md` (original, 777 lines)** — described RBAC / RLS / `hospital_id` / `X-Hospital-Id`
  / Docker / a Clerk webhook, none of which exist. Archived at
  [archive/backend-CLAUDE.md.orig](archive/backend-CLAUDE.md.orig); see
  [0003](0003-archived-backend-claude-md.md). Replaced with a correct stub.
- **`backend/README.md`** references `CLAUDE_AUTH_MULTI_TENANT_HMS.md` — that file does **not** exist.
- **`roadmap/`** — refreshed 2026-09-27 to match the code: `README.md` is a status dashboard,
  `hms-v1/ROADMAP.md` holds the phases/priorities, `hms-v1/TRACKING.md` the shipped log and decisions.
  The original 3-week plan (monorepo, `hospitalId` tenancy, ~10 modules) is archived at
  `roadmap/archive/hms-v1-original-plan/` — never authoritative. The roadmap still ranks below code:
  if they disagree, the code wins and the roadmap gets updated.
- **Stale inline comments**: `webapp/.env` mentions `X-Hospital-Id` (code sends `X-Org-Id`).

## Security note (recorded, not acted on in this setup task)

Both `backend/.env` and `webapp/.env` are **committed** with a live-looking Clerk `sk_test_...`
secret, and each `.gitignore` has its `.env` ignore lines commented out. This is an
application-security issue, not part of the AI-setup mandate. **Recommended follow-up (owner action):**
rotate the Clerk secret key and re-enable the `.env` gitignore entries in both repos. This setup does
not modify `.env` files.
