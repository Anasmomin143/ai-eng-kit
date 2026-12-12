# Project playbooks: tailoring every skill without forking it

The kit's skills stay generic so `kit-update` can keep improving them. What a skill must know about
**this** project goes in a playbook: `docs/kit/<skill>.md` (or the folder the `playbooks` setting
names). Every skill reads its playbook first, and the playbook wins where they differ.

A playbook is short (usually 15–60 lines), specific, and written from the code you analysed plus the
user's answers. It points at real files and names real commands. It never repeats the generic skill,
never pastes code, and never holds a secret.

## How to write them

1. **Analyse by area.** For each area the project has (each app or repo, then each layer: API,
   data, UI, auth, jobs, tests, CI), read two or three representative files: one typical handler,
   one typical screen, the schema, one test, the CI workflow. When the agent can run sub-agents,
   send one per area with a narrow brief ("read two controllers and their tests; report the
   conventions with file:line examples") and merge the reports.
2. **Write only what the generic skill can't know.** Ask: "what would a strong engineer new to this
   repo get wrong on their first change?" That goes in. Anything the skill already says doesn't.
3. **Confirm the non-obvious.** A convention you inferred from two files is a guess until the user
   confirms it: put the uncertain ones in a grill round before writing.
4. **Keep them true.** The `feature` and `review` skills update a playbook when a convention it
   states changes. Re-running setup in re-tune mode can refresh them.

## What goes in each

| Playbook | Contents |
|---|---|
| `context-router.md` | The class → files map for this project: for UI work read X and Y; for the API, Z; schema at …; the 3–6 files that explain most of the system. What to never open (generated, vendored). |
| `feature.md` | Layer-by-layer implementation rules with file pointers: how an endpoint is shaped (controller/service split, validation, error mapping, response casing, list vs detail shapes), how a migration is made, how the UI reads and writes data (the data hook, the form pattern, where logic lives), shared components to use, lazy-loading rule, which tests to add where. The verify commands per repo. |
| `debug.md` | Symptom → layer map with this project's specifics (what a 404 means across tenants, where errors are mapped, where logs go), how to reproduce (seed data, a curl with the right headers), known traps. |
| `review.md` | The project-specific gates: the isolation rule as a check, fields a response must never carry, UI rules (shared components, phone width, dark mode), performance traps seen before. |
| `ship.md` | Repo order, which repos change together, extra PR body sections, the UI walkthrough route and sign-in note, where screenshots go, anything CI needs. |
| `ticket.md` | Which repo, labels and priorities mean what, extra template sections (e.g. Backend / Frontend / Design always), the definition of a good acceptance criterion here. |
| `epic.md` | The question bank's decided defaults for this product (numbering pattern, lookup lists, permissions model, document templates), the team's logins, how the work is usually split into parts and waves. |
| `triage.md` | What counts as minor vs major in this product, who usually owns which area. |
| `dev.md` | Anything the `dev.*` settings can't say: services to start first (database, queues), how to reset, known port clashes. |
| `seed.md` | The seed command, its flags, its safety guard, and which account it targets. |
| `screenshot.md` | How to reach a page (tenant subdomains, a start URL), widths, dark mode, where evidence goes. |
| `kt.md` | What every newcomer must know that the code can't show: who owns which area, environments and how to get access, the journeys to trace first per role, docs that are known to be stale. |
| `seo.md` | The public site's decisions already made (analytics, structured data, what not to suggest again). |
| `status.md`, `docs-sync.md`, `release.md` | Where plans live, the API reference to keep in sync, deploy order and notes. |
| `grill.md` | House defaults for interviews: boundaries to always put on the tree, preferred question count. |

Write only the playbooks for skills this project will use (no `seo.md` without a public site, no
`seed.md` without a database). Each starts with one line saying what it tailors:

```markdown
# feature — <project name>

Tailors the kit's `feature` skill. Generic steps stay in the skill; this file holds what is specific here.

## API (backend/)
- Thin controller, logic in the service: see `src/orders/orders.controller.ts:12` and `orders.service.ts:30`.
- …
```

## Adopting a project that already has its own skills

When the project already has hand-written skills (`.claude/skills/<project>-feature`, …) that
overlap the kit's, offer to fold their project-specific content into playbooks so one set of
generic skills serves every agent. Keep the old skills until the user confirms the playbooks cover
them; never delete them unasked. A project skill with no kit counterpart stays as it is (and is
linked across agents, setup step 5).
