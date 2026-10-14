# Feature: Support (tickets to AppZad)

Any member of an organization can send AppZad a support ticket: a subject, a description and one
optional file. It is **write-only** in V1 (backend#50): once submitted, the user can't see, track or
edit it, and there are no replies or statuses. AppZad support reads tickets **in the database**
(SQL / Prisma Studio). There is no admin UI and no platform-staff role.

## Behavior

- **One endpoint:** `POST /hms/support/tickets` (`OrgAccessGuard`: any ACTIVE member, no admin role).
  There is **no GET, PATCH or DELETE**, and the attachment is never sent back by any route.
- **`multipart/form-data`**, not JSON, so the file goes as bytes (base64 in JSON would be a third
  larger). Text fields `subject` (required, max 120) and `description` (required, max 2000), both
  trimmed; the description's CRLF line breaks (as browsers send them) are stored and counted as LF.
  Unknown fields (`organization_id`, `created_by`, …) → 400. Returns `201 { id }`.
- **Attachment** (field `attachment`, at most one): PNG, JPEG or PDF, max **2 MB**. Multer
  (`FileInterceptor`, memory storage) stops at 2 MB with **413**. The service then checks the declared
  type against the allow-list **and** that the file's first bytes match it (so a renamed HTML file
  sent as `application/pdf` fails) → 400 `message: { attachment: … }`. The file goes to R2 first, under
  `orgs/<org>/support-tickets/<uuid>.<ext>`, and the row then keeps `attachment_key` with the original
  name and type ([file storage](../operations/file-storage.md), backend#107). If R2 fails → `503`
  `message: { attachment }` and no ticket is saved.
- **Tenancy:** `organization_id` comes from `X-Org-Id` (the guard) and `created_by` from the signed-in
  user, never the body. Nothing logs the description or the file.
- Tickets are deleted with their organization (`ON DELETE CASCADE`); deleting the author keeps the
  ticket (`created_by` → null).

## Where the code is

**Backend** (`backend/src/support/`): `support.controller.ts` (`@UseGuards(OrgAccessGuard)` @
`hms/support`, `POST tickets` with the multer limits), `support.service.ts` (type + signature check,
upload to R2, then `create` selecting only `id`), `support.dto.ts` (`CreateSupportTicketDto`, `MAX_ATTACHMENT_BYTES`),
`support.module.ts`. Model `SupportTicket` → table `support_tickets` (migration `..._support_tickets`).

**Frontend** (`webapp/app/(hms)/(shell)/org/[slug]/support/`): `page.tsx`, `support-form.tsx`
(subject, description, native file input with *Remove file*; a wrong type or a file over 2 MB is
flagged as soon as it's picked; on success the shared `SuccessCard` says "Ticket submitted" with
*Back to Dashboard*), `actions.ts` (`attachmentError`, `submitTicket`: builds the `FormData`, maps
413 to the attachment field). `lib/api.ts` leaves a `FormData` body's `Content-Type` to the browser
(it carries the multipart boundary). Sidebar: **Support**, the Settings sidebar's last item (not in the main sidebar).

**Tests:** `backend/test/support.e2e-spec.ts` (with and without a file, org + author on the row,
413, wrong type or bytes, field validation, CRLF, `organization_required`, non-member 403, no read
routes); `support/actions.test.ts`, `support/support-form.test.tsx`, `lib/api.test.ts`.

## Out of scope (V1)

Viewing, replying to or tracking tickets, status changes, email notifications, a staff admin UI,
rate limiting, virus scanning.
