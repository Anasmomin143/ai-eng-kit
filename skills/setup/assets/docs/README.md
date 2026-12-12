# docs/ — project knowledge base

A **compact index and decision memory**, not a copy of the code. Each file is short: pointers to real
files, the non-obvious decisions, and the gotchas a future session needs. The ai-engineering-kit skills
(`context-router`, `feature`, `debug`, …) load these on demand, whichever coding agent runs them.

The kit's `setup` skill writes these from your code and your answers. By hand: fill in the files
below from your actual code and delete any your project doesn't need.

| File | Holds |
|---|---|
| `architecture/overview.md` | Topology, request pipeline, cross-cutting concerns — with file pointers |
| `domain/model.md` | Entities, relationships, invariants |
| `api/conventions.md` | Endpoint/contract shape, error & validation conventions |
| `database/conventions.md` | Schema/migration/query conventions and gotchas |
| `frontend/conventions.md` | UI patterns, data-fetch/mutation pattern, state handling |
| `features/<name>.md` | Per-feature behavior + file pointers |
| `decisions/NNNN-*.md` | Numbered decision records (why, not how) |
| `progress/state.md` | What's built vs planned; open follow-ups |
| `development/workflow.md` | How the skills work in this project; tooling posture (agents, MCP servers, CLIs) |
| `kit/<skill>.md` | Playbooks: each kit skill tailored to this project (paths, commands, house rules); the skill reads it first |

**Rules:** code is the source of truth; when a doc disagrees with code, fix the doc. Don't duplicate
source or dump API responses. Update the smallest relevant doc after meaningful work.
