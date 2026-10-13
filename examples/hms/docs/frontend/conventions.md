# Frontend conventions (webapp)

Next.js **16** (App Router) · React 19 · Tailwind **v4** · `@clerk/nextjs`. Built on the **Cruip Mosaic**
template.

## The #1 rule: HMS code lives in three places only

```
app/(hms)/          ← all product pages & layouts
components/hms/      ← product chrome (shell, sidebar, navbar, profile-dropdown, logo)
lib/                 ← api.ts, org.ts, utils.ts
```

**Everything else is untouched Cruip Mosaic demo code** — `app/(default)`, `(alternative)`, `(auth)`,
`(onboarding)`, `(double-sidebar)`, `(pay)`, most of `components/`, all of `data/`. It is still
auth-gated and reachable "for reference," but it is **not the product**. When routing context or
editing, **ignore these dirs** unless the task is explicitly about the template.

`components/ui/*` are **Mosaic's** components, **not shadcn** (there is no `components.json`). Only
`popover.tsx`/`calendar.tsx` use Radix (Mosaic's datepicker). HMS pages mostly hand-roll plain
`<table>`s and forms. Charts go through `components/hms/chart.tsx` (a thin Chart.js wrapper that follows
the light/dark theme; its `SERIES` colors are the fixed categorical order), not Mosaic's demo charts.

## Auth & middleware

- **Each org has its own hostname**: `{slug}.<root domain>` (`NEXT_PUBLIC_ROOT_DOMAIN`, locally
  `localhost:5173`; parsing and URL helpers in `lib/org-host.ts`). Pages still live under
  `app/(hms)/(shell)/org/[slug]/`. Links inside an org are host-relative (no `/org/<slug>` prefix), and
  another org is another host, so switching is a full page load (`orgUrl()`).
- **`proxy.ts` is the middleware** (Next 16 renamed `middleware.ts` → `proxy.ts`). It requires a Clerk
  session on all routes except `/sign-in*` and `/sign-up*`. On an org host it rewrites `/<path>` to
  `/org/<slug>/<path>`. It 308-redirects `www.<org>.<root>` to `<org>.<root>`. It returns **404** for
  unknown hosts and for old `/org/...` URLs, so each page has one URL. On the root host it redirects
  legacy bare paths (`/doctors`, `/appointments`, …) → `/home`.
- **`/home`** (`app/(hms)/home/home-redirect.tsx`, root host) is the landing page. There's no picker:
  it goes to the **first** org the user can access, on its **Dashboard** (`?to=` picks another page
  within it). There's no "last visited" org, because `localStorage` is per host. With no orgs it shows
  **No Organization Access** (`components/hms/no-org-access.tsx`). Switching and creating orgs happens
  in the **profile dropdown** (org list + `create-org-modal`).
- The Clerk token is fetched **per request in the browser** (`useApi` → Clerk `getToken()`) and sent as
  the `Authorization` header. App code never stores it.
- `CLERK_SECRET_KEY` is server-only: `proxy.ts` (the Clerk middleware) is the one thing that reads it.
  `.env` is gitignored; `.env.example` lists the keys.
- `next.config.js` sends the anti-framing and hardening headers on every route (`frame-ancestors
  'none'`, `X-Frame-Options: DENY`, `nosniff`, `Referrer-Policy`, HSTS with `includeSubDomains` for the
  organization subdomains) and turns off `X-Powered-By`. There is no script CSP yet (Clerk needs its own
  allowances).

## Calling the backend

All backend calls go **from the browser** straight to `NEXT_PUBLIC_API_URL` (visible in the Network tab;
the backend allows the origin via CORS).

- **`lib/api.ts`**: `useApi()` returns `api(path, init, orgId?)`, which adds the token and, when given,
  `X-Org-Id`. Base `${API_URL}/api/v1`, `cache: "no-store"`, returns the **raw `Response`**. Bodies
  are JSON (`Content-Type: application/json`) except a `FormData` body (a file upload, e.g. Support),
  whose multipart `Content-Type` the browser sets.
  `useQuery<T>(path, orgId?, notFoundOn400?)` GETs JSON, dedupes identical in-flight requests, and throws
  on non-2xx (with `notFoundOn400`, a 400/404 becomes the 404 page).
- **`lib/org.tsx`**: `OrgContext` + `useOrg()`; `useOrgApi()` / `useOrgQuery()` are `useApi`/`useQuery`
  bound to the current org's **id**. **Slug is routing; id is authorization.**
- **`components/hms/org-gate.tsx`**: every page under `org/[slug]` renders inside `OrgGate`, which
  resolves the host's slug through `GET /orgs` (only the user's orgs). When the slug isn't one of them
  it shows **No Organization Access**, which lists only the user's own orgs, so an unknown slug and a
  forbidden one look the same. There's never a fallback org. The client only selects; the backend
  `OrgAccessGuard` decides.

## Rendering & mutation pattern

- **`page.tsx` is a thin server wrapper** (metadata + one client component; `[id]` pages only
  `await params` to pass the id). The client component
  **reads** with `useOrgQuery(path)` (or `useQuery` for org-independent reference data) and shows
  `<Loading />` until data arrives.
- **Writes** go through a plain async helper in the feature's `actions.ts` (e.g. `saveDoctor(api, id,
  form)`, `saveConfiguration(api, form)`), called with `useOrgApi()`. These are ordinary client functions,
  **not** Server Actions: no `"use server"`, no `requireOrg`.

## Forms

- **Plain HTML forms + `useState`.** No react-hook-form, no zod. Native validation (`required`,
  `pattern`, `type="email|tel|url|date"`, `maxLength`). Uncontrolled inputs via `defaultValue`.
- Submit via **`onSubmit`** (`preventDefault` → `await saveX(api, new FormData(form))`). Keep `saving`
  and `errors` in `useState`, and disable the button while saving. Fields keep their values when the API
  returns errors.
- **Backend errors → field errors:** the backend sends an error about one field, validation errors
  included, as `message: { <field>: "Sentence." }`, and the `saveX` helper's `parseFieldErrors`
  (`lib/api.ts`) passes it through as the `FieldErrors` map keyed by input `name`. A plain-string
  message is a fallback: a sentence is kept as it is under its first word, lowercased ("Doctor not
  found" → `doctor`); an older `field_name must …` string goes under that field without the name. Some
  helpers special-case statuses (e.g. appointments: 409 → `time_slot`, 404 → `doctor`). Keep input
  `name`s equal to the DTO field names. An error whose key matches no input on the form shows in the
  form's banner as the sentence alone, never as `field_name: …` (appointment form, prescription).
- Success → `router.push(...?saved=created|updated|deleted)` where a list page shows the banner, or an
  inline success message on single-record pages (e.g. Configurations).

## States

- `components/hms/loading.tsx` is the shared loading state. A failed `useQuery` throws to
  `app/(hms)/error.tsx`, an error card with **Try again** / **Go to home**. The dashboard keeps its own
  route `error.tsx`; `app/global-error.tsx` shows the same card when the root or Clerk layout itself fails. Field errors render inline; empty tables show a "No … found." row. Deleting the
  last row on the last page steps back a page.

## Tooling

- **pnpm** (`packageManager` field; use `corepack pnpm` if pnpm isn't on PATH). CI installs with
  `--frozen-lockfile`, so keep `pnpm-lock.yaml` in sync after dependency changes (`package-lock.json`
  also exists but CI ignores it).
- Scripts: `dev` (`next dev --turbopack -p 5173`), `build`, `start`, `lint` (**runs `eslint --fix`**, so for
  checking use `pnpm exec eslint .`), `format`, `test` / `test:cov` (Vitest).
- **Vitest** runs in jsdom with Testing Library (`vitest.config.ts`, `vitest.setup.ts`). Tests sit next
  to the code as `*.test.ts(x)`; mock Clerk and `next/navigation` as in
  `components/hms/profile-dropdown.test.tsx`. Coverage is scoped to the HMS product dirs.
- `tsc --noEmit` needs Next's generated types first (`pnpm exec next typegen`); they're gitignored.
  `scripts/verify-ci.sh` runs the whole CI sequence locally.
- Tailwind v4 has **no JS config**; theme is in `app/css/style.css` (`@theme`, `@plugin`,
  `@custom-variant`). Accent is violet-500.
