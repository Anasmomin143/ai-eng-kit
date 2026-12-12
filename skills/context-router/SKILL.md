---
name: context-router
description: Route a coding task to the minimum context it needs before reading code. Use at the start of any work on this project — building or changing a feature, fixing a bug, reviewing, or answering "how does X work" — to decide which few files and docs to load instead of scanning the repo. Classifies the request (UI, frontend, backend, API, database, auth, testing, security, cross-cutting) and names only the relevant files.
license: MIT
allowed-tools: Read, Grep, Glob, Bash(git status), Bash(git log *), Bash(graphify query *)
---

# Context router

**Project playbook.** If the project has `docs/kit/context-router.md` (or the folder the `playbooks` Kit
setting names), read it first: it is this skill tailored to the project by the `setup` skill, and
its steps, paths, commands and rules win over this file's defaults where they differ.

Goal: load the **minimum** context for the task, then stop. Never read a whole repo.

This skill is project-agnostic — it learns the project's specifics from that project's own entry file
and `docs/` (the convention in [references/methodology.md](references/methodology.md)). If those don't
exist, fall back to reading the code directly and keep the footprint small.

## Step 1 — read the entry point

Read the project's **entry file**: `AGENTS.md` at the project root (or `CLAUDE.md` / `GEMINI.md` when
that is where the project keeps its instructions). It is small and stable, and states the project's
boundaries, repo map, conventions, and where knowledge lives. Everything below routes relative to what
it declares. Skip this read if the entry file is already in context.

## Step 2 — classify the request

Pick the primary class (add one neighbor only when the task truly crosses a boundary):

- **UI / frontend** — a page, form, list, layout, styling, client interaction.
- **Backend / API** — an endpoint, controller/handler, service, DTO/validation, error/status behavior.
- **Database** — schema, migration, query, constraint, seed.
- **Auth / tenancy** — sign-in, sessions, access/permission checks, isolation.
- **Testing** — adding/adjusting tests or verifying behavior.
- **Security** — isolation, secrets, injection, validation review.
- **Cross-cutting / feature** — needs both a backend change and a UI change (most feature requests).

## Step 3 — load only the matching slice

Always: the entry file. Then, by class, load the matching `docs/*` **and** read only the specific source
files those docs point to (not the directory around them):

| Class | Docs to load | Then read (code) |
|---|---|---|
| UI / frontend | `docs/frontend/conventions.md` + the relevant `docs/features/*.md` | the specific page/component/action files the feature doc names |
| Backend / API | `docs/api/conventions.md` (+ `docs/domain/model.md` if data-shaped) | the specific handler/service/DTO files for the endpoint |
| Database | `docs/database/conventions.md` + `docs/domain/model.md` | the schema + the relevant migration(s) + the querying code |
| Auth / tenancy | `docs/architecture/overview.md` + the relevant `docs/decisions/*` | the auth/tenancy guard/middleware files |
| Testing | `docs/api/conventions.md` + the feature doc | the existing test file for that feature (mirror its pattern) |
| Security | the relevant `docs/decisions/*` + `docs/api/conventions.md` | only the code paths in scope |
| Cross-cutting / feature | the matching `docs/features/*.md` + both `api` and `frontend` conventions | the endpoint files **and** the page/action files for that feature |

Find the feature doc by **listing `docs/features/`** and picking by topic. Don't rely on a mapping
written into a skill or remembered from earlier; features get added and a hardcoded map goes stale.

If a needed doc is missing, read the code directly and keep it minimal — and note that a doc could be
added later.

**Code graph, if the project has one.** When the docs don't name the files you need, or the question is
about connections ("what calls this", "what breaks if this changes"), check for a Graphify graph
(`graphify-out/graph.json` at the project root or in the repo you're working in). If it exists and the
`graphify` CLI is installed, ask it first — `graphify query "<what you need>"` — then read only the few
files it points to that the task needs. Otherwise use a targeted code search. Never build or rebuild the
graph unless the user asks.

## Step 4 — expand only on a real boundary crossing

Add a neighboring class **only when the task needs it** (a new UI that needs a new endpoint → add the
Backend row). A frontend-only visual change reads no database/backend code; a backend-only fix reads no
frontend code.

## Step 5 — honor the project's exclusions

The `exclude` key in the entry file's `Kit settings` block, the entry file's prose, and
`docs/development/workflow.md` may name directories to skip (vendored/template/demo
code, generated output, planning repos, archived docs). **Do not read those unless the task is explicitly
about them.** Prefer targeted searches and reads over broad scans; read code before docs to confirm
current behavior.

## Output

State the class and the exact short list of files you will read — then read them. If unsure between two
classes, name the narrower one and expand only if the code proves you need more.
