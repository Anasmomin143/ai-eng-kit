# 0005 — A hospital's day is India time

**Status:** Accepted (2026-09-29, Step 5 dashboard, backend#22).

## Context

"Today" meant different things in different places: OP numbering, OP validity and the `active` filter
used the **UTC** date; the patients / OPs / doctors `date_from`–`date_to` (and `created_*`) filters
used **UTC** days; the appointments "Upcoming only" filter used the UTC date; PDFs print **India time**.
Between 00:00 and 05:30 IST these disagree: a 1 AM OP got the previous day's number and was listed
under the previous day. The dashboard counts a day's work and links each number to its filtered list,
so they must share one definition.

## Decision

- A day is an **India-time day** (UTC+05:30, no daylight saving) for every organization.
- One helper per repo: backend `src/common/day.ts` (`today()`, `dayRange(from, to)` for timestamp
  columns); webapp `hospitalToday()` in `lib/utils.ts`. Everything that asks "which day" goes through
  them: the dashboard, the created-date list filters, OP numbering / validity / `active`, and
  "Upcoming only".
- Date-only columns (`appointment_date`, `validity`, `dob`) are calendar dates and are compared as
  such; only timestamps (`created_at`) are converted.

## Consequences

- Records created between 00:00 and 05:30 IST now belong to that Indian day (lists, counts, OP number).
- A hospital outside India would need an organization time zone: that is the extension point
  (the `ponytail` notes in both helpers).
- Browser-side date pickers still default to the browser's own date (DOB limits, the prescription's
  next-visit minimum), which is the same day for staff in India.
