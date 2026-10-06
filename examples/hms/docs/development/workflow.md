# Development workflow (how this AI setup works)

This repo is set up so short requests work without re-explaining the project each time. The mechanism
is **skills + a compact knowledge base** — no heavyweight multi-agent framework.

## The loop

```
Request → route context (hms-context) → inspect actual code → plan → implement
        → verify (build/lint/typecheck/tests, proportional to risk)
        → review (quality gates) → update only affected docs → report
```

## Skills (in `.claude/skills/`)

The skill folders live in `.claude/skills/` (where Claude Code reads them); `.agents/skills/` holds a
link to each one so Codex, Gemini CLI and Antigravity find the same skills. After adding a skill, run
`bash ai-engineering-kit/scripts/init-project.sh --adopt .` from the HMS root to link it. The `/hms-*`
invocations below are Claude Code's; other agents pick a skill from its description.

| Skill | Invoke | Purpose |
|---|---|---|
| `hms-context` | auto, or `/hms-context <task>` | **Context router.** Classifies the task and names the *minimum* files/docs to load. |
| `hms-feature` | `/hms-feature <request>` | End-to-end feature workflow (route → build → verify → review → doc update → report). |
| `hms-review` | `/hms-review` | Quality gates on the current diff (correctness, tenant isolation, security, UX, regression). |
| `hms-debug` | `/hms-debug <problem>` | Systematic root-cause from the symptom (status code / error), minimal fix, verify. |
| `hms-ticket` | `/hms-ticket <what>` | Writes a ticket from the code (Summary, Current/Expected behavior, Backend, Frontend, Acceptance criteria, Out of scope) and, on a yes, creates it **always in `appzad-org/backend`**, whichever repos it touches; puts it on the board. |
| `hms-status` | `/hms-status` | Syncs **every** repo under `HMS/` to `develop` in one script call (asks about dirty ones), then reports built-vs-planned from `docs/progress/state.md`. |
| `hms-ship` | `/hms-ship <feature>` | Fresh `feature/*` branch off `origin/develop` per changed repo → stage only the feature → verify → test UI changes in Claude in Chrome, recording GIFs → commit → push → GIFs pushed to the repo's `pr-assets` branch → linked PRs into `develop` (ready for review, not drafts) created with the GIFs already in the UI PR's description (no browser upload, no AI attribution) → local GIFs deleted from `~/Downloads` once their published copies check out → issue to *In review*, and for a bug a root cause + fix comment on it (1–2 lines each). |
| `hms-announce` | `/hms-announce` | Marks PRs with passing checks ready (out of draft) and their issue *Ready to test*, then writes a short plain team message with the PR links. The message is output only. |
| `hms-release` | `/hms-release [repo...]` | Promotes `develop` to `main`: for every repo with unreleased changes (skips the rest) opens one release PR (base `main`, head `develop`, or refreshes the open one) whose body lists the resolved tickets (`Closes` / `Part of`), the included PRs, migrations, env/dependency changes, deploy order and tests, with no AI attribution. Never merges. |
| `hms-sync` | `/hms-sync` | Every repo to its default branch and pulled (asks about dirty ones), the kit's `examples/hms` synced with the HMS root in whichever direction changed (conflicts reported, never overwritten), and merged PRs that never reached `develop` flagged. |
| `hms-dev` | `/hms-dev [up\|down\|restart\|status\|preflight]` | Preflight (env keys, Postgres, dependencies, lockfile, migrations), start/stop both servers, health checks. `preflight` alone brings the environment up to date without starting anything. |
| `hms-seed` | `/hms-seed` | Realistic demo data for your org in the local DB (`npm run db:seed`); dry run first, clear only with a yes. |
| `hms-docs-sync` | `/hms-docs-sync` | Drift report (merged PRs vs `state.md`, routes vs README, missing feature docs, kit copy), then smallest doc fixes. |
| `hms-screenshot` | `/hms-screenshot <route> [PR#]` | Screenshot a page from your logged-in Chrome; optionally attach it to a PR comment (asks before posting). |
| `test-driven-development`, `security-and-hardening`, `performance-optimization`, `ci-cd-and-automation` | auto, by description | General workflows for what the `hms-*` skills don't cover. Copied from [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) 0.6.12 (`a06bc63`, MIT; keep each folder's `LICENSE`). Only the TDD and security `description` lines were narrowed, so they load for risky work instead of on every change. Don't edit the bodies; to update, re-copy the folders from a newer tag and re-apply those two lines. |

**Start of work.** `hms-feature` and `hms-debug` begin with the `hms-sync` script, so everyone works
from current code, skills and `AGENTS.md`. They skip it when the work continues a branch that has an
open PR. Next comes `hms-dev preflight` when the work needs the app, database or tests, then
`graphify update .` if you have a graph.

Typical chains: `hms-ticket` → `hms-feature <issue>` (or `hms-debug <issue>`) → `hms-ship` →
`hms-announce` (+ `hms-screenshot` for UI); `hms-sync` → `hms-status` → `hms-docs-sync`.

**Issue status.** Issues move on the team's GitHub Project board (Status field):
picked up (`hms-feature`/`hms-debug`) → *In progress*; PR opened (`hms-ship`) → *In review*;
announced (`hms-announce`) → *Ready to test*. Closing it stays with the tester. All of them call
`.claude/skills/hms-ticket/status.sh`, which needs the gh `project` scope once:
`gh auth refresh -s project`. A missing scope is reported, never blocks the work.

Each skill is intentionally small and pulls detail from `docs/` on demand (progressive disclosure)
rather than embedding it. Skills auto-trigger on their `description`, or you can call them by name.

## Context strategy (token efficiency)

1. Always start from `AGENTS.md` (small, stable; `CLAUDE.md` and `GEMINI.md` just import it).
2. Let `hms-context` pick the slice for the task class. **Do not read whole repos.**
3. **Skip** the Cruip Mosaic demo dirs in webapp (everything outside `app/(hms)`, `components/hms`,
   `lib/`) and the `roadmap/` repo unless the task is explicitly about them.
4. Prefer `grep`/targeted reads over broad scans. Read code before docs to confirm current behavior.
5. Expand context only when the task actually crosses a boundary (UI change that needs a new endpoint,
   etc.).

## Source-of-truth & doc maintenance

- When code and a doc disagree, **code wins** — fix the doc and say so
  (see [../decisions/0002-source-of-truth-and-stale-claude-md.md](../decisions/0002-source-of-truth-and-stale-claude-md.md)).
- After meaningful work, ask: *did this create knowledge a future session needs?* If yes, update the
  **smallest** relevant doc:
  - new/changed feature → `docs/features/*`
  - architecture choice → `docs/decisions/*` (new numbered record)
  - API/DB/frontend convention → the matching `docs/*/conventions.md`
  - what's now built → `docs/progress/state.md`
- **Do not** duplicate source code, dump API responses, or log verbose debugging into docs. Docs are a
  decision/index memory.

## Tooling / MCP posture

- Native Claude Code (Bash, file tools, Explore, `gh`) covers git, running the apps, and Postgres
  (`psql`/`npx prisma` are already in the `.claude/settings.local.json` allowlists).
- **Recommended, not yet configured:** the **Playwright MCP** for webapp end-to-end smoke tests (the
  frontend has no test framework) — use it for the booking flow when UI regressions matter. It's UI-only.
- **Do not** wire a production-database or secret-bearing MCP. Keep the MCP surface minimal.
- **Graphify (optional, local):** a code graph that `hms-context` queries for "what calls this / what
  breaks if this changes". To set it up once per machine:
  - Install it with `uv tool install graphifyy==0.9.76`. The package name has two y's.
  - From the HMS root, run `graphify extract . --code-only`. Nothing leaves the machine.
  - The root `.graphifyignore` keeps the graph to product code, leaving out Mosaic demo, kit, roadmap
    and docs. `graphify-out/` lands at the HMS root, outside every repo, so it never makes a repo
    dirty.
  - Keep `--code-only`: without it, Graphify sends docs to whichever model provider has an API key in
    your environment.
  - Don't run `graphify install` or `graphify <agent> install`. They edit `AGENTS.md`/`CLAUDE.md` and
    add hooks.

## Running locally (quick reference; full steps in each README)

```bash
# backend  (needs local Postgres + backend/.env)
cd backend && npx prisma generate && npx prisma migrate deploy && npm run start:dev   # :8080

# webapp   (needs webapp/.env with API_URL + Clerk keys)
cd webapp && pnpm dev                                                                 # :5173
```

Backend tests: `npm test` (unit, Vitest), `npm run test:e2e` (needs local Postgres). Lint: `npm run lint`
(oxlint). Webapp: `npm run lint` (eslint); no tests yet.
