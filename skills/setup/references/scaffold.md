# New project: grill → choose the stack → scaffold → prove it → plan

For an empty folder (the scan says `source files: 0`) or one with only a README and notes. The user
offers ideas; you offer options. Nothing is generated until they approve the plan.

## 1. Grill the product first (stack comes second)

Run the `grill` skill's interview on the product before any technology question. These answers decide
the stack, so ask them first:

1. **What it is and who uses it** (one or two sentences), and the first thing a user must be able to
   do (the walking skeleton's one flow).
2. **Surfaces:** web app, public marketing site, mobile app, desktop app, API for third parties,
   CLI, background jobs, browser extension. Which are needed now, which later.
3. **Data:** what is stored; relational or not; files or images; multi-tenant (organisations,
   workspaces) or per-user; personal, health or payment data (raises the security bar).
4. **Users and access:** sign-in needed? Social logins, email links, SSO, roles?
5. **Scale and constraints:** expected users in the first year, offline use, real-time updates,
   regions or data-residency rules, the oldest browser or device that must work.
6. **Team and skills:** who will maintain it and which languages they know best. **This usually
   decides the stack**: a team fluent in Python should not get a Go backend because it is trendy.
7. **Hosting and budget:** a preferred cloud or host, managed services allowed, monthly budget,
   anything already paid for.
8. **Repo layout:** one repo, a monorepo with apps and packages, or separate repos per app.

## 2. Offer stacks (2–3 options, one recommended)

Build each option from the answers, as a short table: language, framework per surface, database
and ORM, auth, styling and component kit (web), tests (unit, end-to-end), lint and format, package
manager, CI, hosting fit. Say **why** each fits and what it costs (learning curve, hosting, lock-in).
Recommend the one that best matches the team's skills and the simplest thing that works; flag
anything heavier than the product needs.

Ask with the environment's multiple-choice tool (one decision per question): the stack option first,
then the open sub-choices that matter (database, auth provider, component kit, monorepo tool).
"You decide" uses the recommendation.

### Catalog: official generators (names only; check flags at run time)

| Surface | Common choices | Official generator (verify before use) |
|---|---|---|
| Web app (React) | Next.js · React Router (framework) · Vite + React | `create-next-app` · `create-react-router` · `create-vite` |
| Web app (other) | Nuxt (Vue) · SvelteKit · Angular · Astro (content sites) · SolidStart | `create-nuxt` / `nuxi init` · `sv create` · `@angular/cli new` · `create-astro` · `create-solid` |
| API (Node/TS) | NestJS · Hono · Fastify · Express | `@nestjs/cli new` · `create-hono` · `create-fastify` · (by hand) |
| API (Python) | FastAPI · Django (+ DRF) · Flask | `uv init` then add the framework · `django-admin startproject` · (by hand) |
| API (other) | Go (chi, Echo, std lib) · Rust (Axum) · Java/Kotlin (Spring Boot) · C# (ASP.NET Core) · Ruby on Rails · PHP (Laravel) | `go mod init` · `cargo new` · Spring Initializr · `dotnet new webapi` · `rails new` · `laravel new` / `composer create-project laravel/laravel` |
| Full-stack TS | Next.js alone · T3 stack | `create-next-app` · `create-t3-app` |
| Mobile | Expo (React Native) · Flutter · native (SwiftUI, Jetpack Compose) | `create-expo-app` · `flutter create` · the IDE's new-project wizard |
| Desktop | Tauri · Electron | `create-tauri-app` · `create-electron-vite` |
| Monorepo | pnpm workspaces · Turborepo · Nx | (by hand) · `create-turbo` · `create-nx-workspace` |
| Database | PostgreSQL (default) · SQLite (small/local) · MySQL · MongoDB | ORM: Prisma · Drizzle · SQLAlchemy/SQLModel · Django ORM · GORM · EF Core |
| Auth | the framework's own · a hosted provider (Clerk, Auth0, Supabase Auth, Cognito) · Auth.js / Better Auth | per the provider's quickstart |
| Tests | Vitest/Jest · pytest · go test · Playwright (end-to-end) | the framework's template, or the tool's init |
| CI | GitHub Actions | write `.github/workflows/ci.yml` by hand |

## 3. Research before running anything

Generators change flags and defaults between releases. For every generator in the chosen stack:

- Run its help (`npx <generator>@latest --help`, `<cli> new --help`) and read the current flags. Use
  non-interactive flags where they exist. Otherwise tell the user it will prompt.
- Check the framework's own docs for the current recommended setup (router, styling, linting) when
  the help output leaves a choice open. A web search or a fetch of the official docs is fine; read the
  official site, not a blog.
- Pin nothing from memory: let the generator pick current versions, then record what it installed.
- Note the Node, Python, Go or other runtime version it needs, and check the machine has it
  (`node -v`, `python3 --version`). If it's missing, say how to install it; don't install runtimes
  yourself.

## 4. Show the plan, then scaffold (only after a yes)

The plan lists:
- the folder layout (single repo, monorepo `apps/*` `packages/*`, or sibling repos),
- every generator command with its flags,
- what you add on top: lint and format config (check-only scripts), the test setup with one passing
  test per app, `.env.example` (key names only), `.gitignore`, a `verify` script that mirrors CI,
  a CI workflow running it on pull requests, and a README with how to run it,
- the walking skeleton: the one flow from step 1, end to end (a page that calls an endpoint that
  reads the database), so every layer is proven wired.

Then run it. `git init` each repo (default branch `main`), never push, and never create a remote or
a GitHub repo unless the user asks (that is account creation and needs their yes).

## 5. Prove it works

Install, then run each app's lint, typecheck, tests and build, and start the dev servers once with a
health check (the `dev` skill's settings, written in step 6). Fix what fails. A scaffold that doesn't
pass its own checks is not done. Report the real results.

## 6. Then set up the kit as usual

Continue at the setup skill's write step with everything now known: `AGENTS.md` (with the product
description, boundaries and the stack's conventions from the generators' docs), Kit settings
(`verify.*`, `dev.*`, branches, tickets), `docs/` (architecture from the chosen layout,
`decisions/0001-stack.md` recording the options and why this one won), and the playbooks. Offer the
`ship` skill for the first commit and PR only once a remote exists.
