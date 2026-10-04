# Feature: Dashboard (org home)

The organization's home page: **read-only analytics** of the hospital's recent work. Staff land here
after sign-in (and from the sidebar's first item, the logo, the org switcher, and a newly created org).
It informs; it never edits. Work (booking, status changes) happens on the lists.

## Behavior

- **Period**: Today / 7 / 30 / 90 days ending today, India time (`?days=`; the default 30 keeps the URL
  clean, and any other value falls back to 30). See
  [../decisions/0005-hospital-day-is-india-time.md](../decisions/0005-hospital-day-is-india-time.md).
- **Tiles**: the period's appointments, OP visits, new patients and collections, each with ▲/▼ % change
  against the same number of days just before ("new" when that period had none) and one line of
  insight (completed / no-show %, follow-up share, total registered, average per visit).
- **Charts**: visits per day (appointments and OP visits), collections per day, appointments by status,
  OP visits and appointments by doctor (top 8), collections by payment mode, patients seen (new vs
  returning, gender, age groups), OP visits by visit mode, busiest time slots (cancelled bookings don't
  count). Each shows "No data for this period" when it has nothing.
- **Today's appointments**: read-only (time, patient, doctor, status badge), at most 50, scrolling
  inside its card; "View all" opens today's filtered list.
- **Drill-down, navigation only**: tile numbers and legend chips (status, payment mode, visit mode) open
  the matching list filtered to the period (`date_from`/`date_to` plus the chip's filter), so a number
  and its list agree. OPs saved without a payment or visit mode can't be filtered to, so those chips
  aren't links.
- **Collections** count each OP's payable amount, or its final amount when none was entered.
  Collections are **visible to every staff member** (every member is an admin; there is no lower
  role yet). Hide them behind a role when a non-admin role arrives.
- States: skeletons while loading, the last period dimmed while another loads, and a route `error.tsx`
  with **Try again** if the load fails.

## Where the code is

**Backend** (`backend/src/dashboard/`):
- `dashboard.controller.ts`: `@UseGuards(OrgAccessGuard)` @ `hms/dashboard`, `GET` only.
- `dashboard.service.ts`: one `$transaction` of org-scoped queries. Appointments (a `DATE` column) are
  grouped in the DB; the period's OPs are fetched lean and summed in JS by India day, because Prisma
  can't group a timestamp by a time zone. The pure helpers (`daily`, `byPaymentMode`, `byVisitMode`,
  `topDoctors`, `patientsSeen`) are unit-tested in `dashboard.service.spec.ts`. Today's rows reuse the
  appointments service's `include`/`toResponse`.
- `dashboard.dto.ts`: `DashboardQuery` (`days` ∈ 1, 7, 30, 90; default 30).
- The days: `backend/src/common/day.ts` (`today()`, `dayOf()`, `addDays()`, `eachDay()`, `dayRange()`).

**Frontend** (`webapp/app/(hms)/(shell)/org/[slug]/dashboard/`):
- `page.tsx` (thin) · `dashboard.tsx` (period picker, tiles, today's table) · `charts.tsx` (the chart
  cards) · `error.tsx` · `dashboard.test.tsx` (the chart wrapper is mocked).
- Charts draw through `webapp/components/hms/chart.tsx`.

## Gotchas

- Appointments count by their `appointment_date` (a plain date); OPs, patients and collections count by
  `created_at` within the India-time day. Both use the same day, so they line up.
- The 90-day cap keeps the OP fetch bounded. If volume grows, move the day buckets to SQL
  (`created_at AT TIME ZONE 'Asia/Kolkata'`).
- "New" patients seen are those whose first-ever OP (`visit_count` 1) is in the period; the "New
  patients" tile counts registrations instead.
- Deleted records drop out of past periods' numbers (everything is a hard delete).
