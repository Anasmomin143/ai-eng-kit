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
`<table>`s and forms.

## Auth & middleware

- **`proxy.ts` is the middleware** (Next 16 renamed `middleware.ts` → `proxy.ts`). It requires a Clerk
  session on all routes except `/sign-in*` and `/sign-up*`, and redirects legacy `/home|/doctors|/appointments`
  → `/select-org`.
- Clerk token is attached **server-side only** (`lib/api.ts` via `getToken()`). **The token never
  touches browser storage.**

## Calling the backend

- **`lib/api.ts`**: `api(path)` for org-independent routes (`/me`, `/orgs`, `/hms/specializations`);
  `orgApi(orgId, path)` adds `X-Org-Id`. Base `${API_URL}/api/v1`, `cache: "no-store"`. Both return the
  **raw `Response`** — callers check `res.ok`/`res.status` and call `res.json()` themselves.
- **`lib/org.ts`**: `getOrgs()` / `requireOrg(slug)` (both React-`cache()`d per request). **Slug is
  routing; id is authorization.** An unknown/forbidden slug → `notFound()` (404). The org **id** (never
  the slug) goes in `X-Org-Id`.

## Rendering & mutation pattern

- **Server Components read** (all `page.tsx`/`layout.tsx` in `(hms)` are `async`, call `api`/`orgApi`
  directly). List pages read filters + `page` from `searchParams` and fetch server-side.
- **Server Actions mutate** — exactly three files: `select-org/actions.ts`,
  `org/[slug]/doctors/actions.ts`, `org/[slug]/appointments/actions.ts`. Each starts with `"use server"`.
- **"A bound argument is not a permission."** Actions receive `slug` bound from the client
  (`action.bind(null, slug, id)`), so **every action re-runs `requireOrg(slug)` server-side** before
  touching the backend. Never remove that re-check.

## Forms

- **Plain HTML forms + `useActionState`.** No react-hook-form, no zod. Native validation (`required`,
  `pattern`, `type="email|tel|date"`, `maxLength`). Uncontrolled inputs via `defaultValue`.
- Forms submit via **`onSubmit` + `startTransition(() => save(formData))`** (not `<form action>`), on
  purpose, **so React doesn't reset fields when the API returns errors** (create-org is the exception —
  it uses `<form action>` since it redirects on success).
- **Backend errors → field errors:** the action parses the NestJS message array (first word = field
  name, strips `user.` / `each value in ` prefixes) into a `FieldErrors` map keyed by input `name`.
  Special cases: appointments treat 409 as a `time_slot` conflict and 404 as unknown `doctor`; org-create
  treats 409 as duplicate slug. **This parsing is fragile — if the backend message shape changes, it
  breaks silently.** Keep frontend field `name`s aligned with backend DTO field names.
- Success → `redirect(...?saved=created|updated|deleted)`; list pages render `?saved`/`?error` as
  green/red banners.

## States

- **No `loading.tsx` / `error.tsx`** in HMS. Unexpected non-OK statuses `throw` (falls to Next's default
  boundary). Field errors render inline; empty tables show a "No … found." row. If you need robustness,
  add boundaries deliberately.

## Tooling gotcha

- `packageManager` says **pnpm**, but both `pnpm-lock.yaml` and `package-lock.json` exist and the README
  says `npm`. Pick one per session to avoid lockfile drift. Scripts: `dev` (`next dev --turbopack`),
  `build`, `start`, `lint` (eslint --fix), `format`. **No test script / framework.**
- Tailwind v4 has **no JS config**; theme is in `app/css/style.css` (`@theme`, `@plugin`,
  `@custom-variant`). Accent is violet-500.
