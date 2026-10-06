# Feature: Dashboard (org home)

The organization's home page: **read-only analytics** of the hospital's recent work. Staff land here
after sign-in (and from the sidebar's first item, the logo, the org switcher, and a newly created org).
It informs; it never edits. Work (booking, status changes) happens on the lists.

## Behavior

- **Period**: one dropdown button showing the period ("Last 30 days · 07 Sep – 06 Oct", or a custom
  range's dates). It opens the presets (Today / Last 7 / 30 / 90 days ending today, the current one
  ticked; `?days=`, the default 30 keeps the URL clean) and a range calendar for a **custom range**
  (`?date_from=&date_to=`): first click starts it, second ends it, future days are disabled, and over
  90 days shows a message with Apply disabled. A URL range the API would refuse (or an unknown `days`)
  falls back to the last 30 days. All days are India time, see
  [../decisions/0005-hospital-day-is-india-time.md](../decisions/0005-hospital-day-is-india-time.md).
- **Tiles**: the period's appointments, OP visits, new patients and collections, each with a sparkline
  of its days, ▲/▼ % change against the same number of days just before ("vs yesterday" for Today,
  "vs the day before" for a one-day custom range; "new" when that period had none) and one line of
  insight (completed / no-show %, follow-up share, total registered, average per visit).
- **Cards** (kept to four on purpose): **visits per day** (appointments and OP visits, a line chart),
  **today's appointments**, **top doctors** (the 5 busiest by OP visits, then appointments, a light bar
  behind each row; names open the doctor), and **status & payments** (appointments by status and
  collections by payment mode, a thin share bar and chips each). A card with nothing in an otherwise
  busy period says so.
- **Empty period** (no appointments, OP visits or collections): the tiles at zero and **one** "No data
  for this period" card with a **Book appointment** link, in place of all the cards.
- **Layout**: from `xl` (1280 px) the page is exactly the viewport height under the navbar: no page
  scroll. Tiles on one row; below them visits per day (8 of 12 columns) over top doctors and status &
  payments, with today's appointments down the right (4 columns, both rows). A card whose content
  doesn't fit scrolls down inside itself, never sideways. Below `xl` the cards stack (two columns from
  `lg`) and the page scrolls, the chart at its fixed height.
- **Today's appointments**: always today's, whatever the period. A read-only list (time, patient over
  doctor, status badge; long names truncate), at most 50, scrolling inside its card; "View all" opens
  today's filtered list. The API returns only what the page shows (visit mode feeds the follow-up
  share on the OP visits tile).
- **Drill-down, navigation only**: tile numbers and legend chips (status, payment mode) open
  the matching list filtered to the period (`date_from`/`date_to` plus the chip's filter), so a number
  and its list agree; doctor names open the doctor. OPs saved without a payment mode can't be filtered
  to, so that chip isn't a link.
- **Collections** count each OP's payable amount, or its final amount when none was entered.
  Collections are **visible to every staff member** (every member is an admin; there is no lower
  role yet). Hide them behind a role when a non-admin role arrives.
- States: skeletons while loading, the last period dimmed while another loads, and a route `error.tsx`
  with **Try again** if the load fails.

## Where the code is

**Backend** (`backend/src/dashboard/`):
- `dashboard.controller.ts`: `@UseGuards(OrgAccessGuard)` @ `hms/dashboard`, `GET` only.
- `dashboard.service.ts`: `period()` turns the query into `from`/`to`/`days` (400 for a half, reversed,
  future or > 90-day range); then one `$transaction` of org-scoped queries. Appointments (a `DATE` column) are
  grouped in the DB; the period's OPs are fetched lean and summed in JS by India day, because Prisma
  can't group a timestamp by a time zone. The pure helpers (`daily`, `byPaymentMode`, `byVisitMode`,
  `topDoctors`) are unit-tested in `dashboard.service.spec.ts`. Today's rows reuse the
  appointments service's `include`/`toResponse`, queried for today (not the period's end).
- `dashboard.dto.ts`: `DashboardQuery` (`days` ∈ 1, 7, 30, 90, default 30; optional `date_from`/`date_to`).
- The days: `backend/src/common/day.ts` (`today()`, `dayOf()`, `addDays()`, `eachDay()`, `dayRange()`).

**Frontend** (`webapp/app/(hms)/(shell)/org/[slug]/dashboard/`):
- `page.tsx` (thin) · `dashboard.tsx` (layout, tiles, empty state, today's table) · `period-picker.tsx`
  (presets, `periodOf()` from the URL, `rangeError()` mirroring the API, the dropdown and range calendar)
  · `charts.tsx` (`ChartCard`, `VisitsChart`, `TopDoctors`, `Breakdown`, `Sparkline`) · `error.tsx` ·
  `dashboard.test.tsx` (the chart wrapper is mocked).
- The line chart draws through `webapp/components/hms/chart.tsx`: a fixed-height box below `xl`, the
  height its flex column leaves from `xl`, the canvas positioned absolutely so it never props the box open. The
  calendar's look is `CALENDAR` from `components/hms/date-picker.tsx`.

## Gotchas

- Appointments count by their `appointment_date` (a plain date); OPs, patients and collections count by
  `created_at` within the India-time day. Both use the same day, so they line up.
- The 90-day cap (presets and custom ranges alike) keeps the OP fetch bounded. If volume grows, move the day buckets to SQL
  (`created_at AT TIME ZONE 'Asia/Kolkata'`).
- The "New patients" tile counts registrations in the period, not first visits.
- Deleted records drop out of past periods' numbers (everything is a hard delete).
