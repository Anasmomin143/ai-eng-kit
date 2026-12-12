# The onboarding guide: template, sizing and role lenses

The `kt` skill writes one guide per role at `<kt.dir>/<role>.md` (default `docs/onboarding/`). The
template below is the full guide. **Size** (from the reader's time) decides how much of each section
is written; the **role lens** decides the order, the depth and which journey is traced.

## Sizing by time

| Time the reader has | Length | What is written |
|---|---|---|
| `30-min` | ~1–2 pages | §1, §2 (journeys and glossary only), §3 (repos, the diagram, one traced request), §5 (setup and run only). Every other section is one line pointing to where it lives. |
| `half-day` | ~3–5 pages | Every section; one traced request per main layer the role touches; the code map down to the second folder level. |
| `multi-day` | ~5–8 pages, plus a plan | Everything in `half-day`, two or three traced requests, the data model's main entities, and §7 as a day-by-day plan (Day 1 · Day 2 · Days 3–5), each day ending in "you can now …". |

**Experience** changes the tone, not the facts:
- `new-to-stack`: one sentence on each framework's idea where it first appears ("Next.js App Router:
  every folder under `app/` is a route"), with the official docs link.
- `knows-stack`: skip framework basics; spend the words on this project's own patterns and the places
  it departs from the framework's defaults.
- `senior`: lead with architecture, boundaries, trade-offs already decided (link `docs/decisions/`),
  and the known weak spots.

## Role lenses

| Role | Order | Trace this | Go deep on | Keep short |
|---|---|---|---|---|
| `frontend` | product → code map (web) → how we work → architecture | a click on a main screen down to the API call and back to the screen | routing, data fetching and caching, forms and validation, shared components, styling, state, error and loading states | database internals |
| `backend` | architecture → code map (API) → how we work → product | one API request from route to database and back | request pipeline (middleware, auth, validation), service layer, data access, migrations, errors and status codes, background jobs, integrations | styling and components |
| `fullstack` | product → architecture → code map (all) → how we work | one main journey end to end, screen to database | the contract between web and API (types, shapes, errors) and where each rule lives | nothing; trim depth evenly |
| `qa` | product → how we work → architecture | a main journey as a user, naming the request each step makes | roles and permissions, test accounts and seed data, environments, existing tests and how to run them, edge rules (limits, validation, statuses) | code structure below the first folder level |
| `product` | product → architecture (one picture) | none in code; each journey as steps and screens | users, journeys, glossary, what is built vs planned (`docs/progress/state.md`), where specs and tickets live | code; name files only where a question would start |

A role not in the table (`mobile`, `devops`, `data`, …): pick the closest lens and say which in §1.

## The template

Write in plain words, short sentences, the project's own names. Every claim about the code cites a real
path in backticks (`src/orders/orders.service.ts`), written from the project root; a multi-repo
project prefixes the repo folder (`backend/src/…`). Always the full path from the root, never a bare
`schema.prisma` or `migrations/`. Write API routes with a leading slash (`/api/v1/orders`) and code
symbols with no slash (`OrdersService.list`), so the checker can tell them from paths. Use symbol
names, not line numbers: line numbers go stale in a week. Link to `docs/` instead of copying it. Anything not found in docs or code is written
as **Not found — ask the team** with the question to ask, never guessed.

```markdown
# <Project name> — onboarding for <role>

Written for a <role> who is <experience wording> and has <time wording>. If that's not you, ask
for your own: "KT me as a <role>".

## 1. Start here
<Two or three sentences: what the product is, for whom, and the one thing to understand first.>

**Your reading plan** — <sized to the time: "30 minutes: read §2–§3, then run the app (§5)" or a
day-by-day pointer to §7>.

## 2. The product
**What it does.** <one paragraph>
**Who uses it.** <user types / roles, one line each, and what each can do>
**Main journeys.** <3–7 numbered journeys, each: the goal, the screens or calls in order, where it starts in the code>
**Words we use.** <glossary table: term · meaning · where it lives in the code (model / table / folder)>
**Built vs planned.** <from docs/progress/state.md or the issue tracker; link, don't copy>

## 3. Architecture
**Repos and stack.** <table: repo · what it is · language and framework · how it is deployed>

<a mermaid flowchart of the parts: clients, web app, API, database, queues, third-party services>

**How a request flows.** <the traced request for this role, as numbered steps, each step a file path
and the function or component that runs; end with what comes back>
**Data.** <the main entities and how they relate; where the schema and migrations live>
**Auth and access.** <how sign-in works, how permissions or tenant isolation are enforced, the file that does it>
**Integrations.** <third-party services and where the code that calls them lives>
**Config.** <where config comes from; env keys by NAME only, grouped by what they configure; which
file documents them (e.g. `.env.example`)>

## 4. Code map
<per repo: a table of the top folders (and the second level for `half-day` and up): folder · what lives here>

**Where to find …** <table: "an API endpoint", "a page", "a shared component", "a migration", "a
test", "an email template", … · the folder and one real example file>

## 5. How we work
**Set up and run.** <the exact commands from the repo, in order; prerequisites (runtime versions,
database, services); or "ask for the dev skill: 'start the app'">
**Tests and checks.** <commands per repo; where tests live; what CI runs>
**Branches and PRs.** <base branch, branch naming, PR rules, reviews; from AGENTS.md and Kit settings>
**Shipping.** <how work reaches production: release flow, deploys, environments>
**Your AI kit.** <the kit skills that matter for this role, one line each: what to say and what it
does — e.g. "Add a date filter to the orders list" → feature>

## 6. <Role> deep dive
<the "go deep on" topics for this role, each: how it's done here, the file that shows it best, the
trap to avoid>

## 7. Where to go next
<multi-day: the day-by-day plan. Otherwise: the docs to read next, in order, and the open questions
marked "ask the team" collected in one list>

---
Last checked against the code on <YYYY-MM-DD>. Re-run "KT me as a <role>" to refresh it.
<!-- kt: role=<role>; experience=<experience>; time=<time>; generated=<YYYY-MM-DD>; commits=<repo>@<short sha>,<repo>@<short sha> -->
```

## The marker

The last line is an HTML comment the `check-guide.sh` script reads. `commits=` lists every repo the
guide describes as `<repo folder>@<short sha of its HEAD>` (`.` for a single-repo project). A re-run
uses it to see what changed since, and re-reads only those areas.
