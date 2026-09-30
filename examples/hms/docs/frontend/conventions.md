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

- **`proxy.ts` is the middleware** (Next 16 renamed `middleware.ts` → `proxy.ts`). It requires a Clerk
  session on all routes except `/sign-in*` and `/sign-up*`, and redirects legacy bare paths
  (`/doctors`, `/appointments`, …) → `/home`.
- **`/home`** (`app/(hms)/home/home-redirect.tsx`) is the landing page. There's no picker: it goes
  straight into the last-visited org (`localStorage`, `LAST_ORG_KEY`) or the first one the user can
  access, on its **Dashboard** (`?to=` picks another page within it). With no orgs it shows the create-org form. Switching and
  creating orgs happens in the **profile dropdown** (org list + `create-org-modal`).
- The Clerk token is fetched **per request in the browser** (`useApi` → Clerk `getToken()`) and sent as
  the `Authorization` header. App code never stores it.
- `CLERK_SECRET_KEY` is server-only: `proxy.ts` (the Clerk middleware) is the one thing that reads it.
  `.env` is gitignored; `.env.example` lists the keys.
- `next.config.js` sends the anti-framing and hardening headers on every route (`frame-ancestors
  'none'`, `X-Frame-Options: DENY`, `nosniff`, `Referrer-Policy`) and turns off `X-Powered-By`. There
  is no script CSP yet (Clerk needs its own allowances).

## Calling the backend

All backend calls go **from the browser** straight to `NEXT_PUBLIC_API_URL` (visible in the Network tab;
the backend allows the origin via CORS).

- **`lib/api.ts`**: `useApi()` returns `api(path, init, orgId?)`, which adds the token and, when given,
  `X-Org-Id`. Base `${API_URL}/api/v1`, `cache: "no-store"`, returns the **raw `Response`**.
  `useQuery<T>(path, orgId?, notFoundOn400?)` GETs JSON, dedupes identical in-flight requests, and throws
  on non-2xx (with `notFoundOn400`, a 400/404 becomes the 404 page).
- **`lib/org.tsx`**: `OrgContext` + `useOrg()`; `useOrgApi()` / `useOrgQuery()` are `useApi`/`useQuery`
  bound to the current org's **id**. **Slug is routing; id is authorization.**
- **`components/hms/org-gate.tsx`**: every page under `org/[slug]` renders inside `OrgGate`, which
  resolves the slug through `GET /orgs` (only the user's orgs) and 404s if it isn't one of them, so
  there's never a fallback org. The client only selects; the backend `OrgAccessGuard` decides.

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
- **Backend errors → field errors:** the `saveX` helper parses the NestJS message array (first word =
  field name, strips `user.` / `each value in ` prefixes) into a `FieldErrors` map keyed by input
  `name`. Some helpers special-case statuses (e.g. appointments: 409 → `time_slot`, 404 → `doctor`).
  **This parsing is fragile: if the backend message shape changes, it breaks silently.** Keep input
  `name`s equal to the DTO field names.
- Success → `router.push(...?saved=created|updated|deleted)` where a list page shows the banner, or an
  inline success message on single-record pages (e.g. Configurations).

## States

- `components/hms/loading.tsx` is the shared loading state. Only the dashboard (the landing page) has an
  `error.tsx` boundary; elsewhere a failed `useQuery` throws to Next's default boundary. Field errors render inline; empty tables show
  a "No … found." row.

## Tooling

- **pnpm** (`packageManager` field; use `corepack pnpm` if pnpm isn't on PATH). CI installs with
  `--frozen-lockfile`, so keep `pnpm-lock.yaml` in sync after dependency changes (`package-lock.json`
  also exists but CI ignores it).
- Scripts: `dev` (`next dev --turbopack`), `build`, `start`, `lint` (**runs `eslint --fix`**, so for
  checking use `pnpm exec eslint .`), `format`, `test` / `test:cov` (Vitest).
- **Vitest** runs in jsdom with Testing Library (`vitest.config.ts`, `vitest.setup.ts`). Tests sit next
  to the code as `*.test.ts(x)`; mock Clerk and `next/navigation` as in
  `components/hms/profile-dropdown.test.tsx`. Coverage is scoped to the HMS product dirs.
- `tsc --noEmit` needs Next's generated types first (`pnpm exec next typegen`); they're gitignored.
  `scripts/verify-ci.sh` runs the whole CI sequence locally.
- Tailwind v4 has **no JS config**; theme is in `app/css/style.css` (`@theme`, `@plugin`,
  `@custom-variant`). Accent is violet-500.
