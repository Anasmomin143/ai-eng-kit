# AI engineering methodology

The method these skills follow. It is deliberately project-agnostic: it relies on a small **`docs/`
convention** (below) that each project fills in, so the same skills work across codebases.

## The loop

```
Request → route context → inspect actual code → plan → implement
        → verify (build/lint/typecheck/tests, proportional to risk)
        → review (quality gates) → update only affected docs → report
```

## Principles

- **Inspect before modifying; reuse before creating; make the smallest change that works.**
- **Code is the source of truth.** When a doc disagrees with the code, fix the doc and say so.
- **Minimum context.** Load `CLAUDE.md` + only the files the task needs. Never read a whole repo, never
  re-summarize the whole project, never duplicate source into docs.
- **Progressive disclosure.** Start small; pull a detail doc only when the task reaches it.
- **Tests proportional to risk.** Cover security-sensitive and correctness-critical behavior; don't pad.
- **No speculative features, premature abstractions, or silent architecture changes.** If a request
  conflicts with a stated project boundary or security rule, stop and explain.

## The `docs/` convention (what makes this portable)

A project adopting this kit keeps a compact, decision/index-oriented knowledge base at its repo root:

```
CLAUDE.md                      # small, stable entry point (purpose, boundaries, commands, rules, DoD)
docs/
├── architecture/overview.md   # topology, request pipeline, cross-cutting concerns (points to files)
├── domain/model.md            # entities, relationships, invariants
├── api/conventions.md         # endpoint/contract shape, errors, validation
├── database/conventions.md    # schema/migration/query conventions, gotchas
├── frontend/conventions.md    # UI patterns, data-fetch/mutation pattern, state handling
├── features/<feature>.md      # per-feature behavior + file pointers
├── decisions/NNNN-*.md        # numbered decision records (why, not how)
├── progress/state.md          # what's built vs planned; follow-ups
└── development/workflow.md     # how these skills work in THIS project; MCP posture
```

Docs are a **compact index and decision memory**, not a copy of the code. Each file is short: pointers to
real files, the decisions that aren't obvious from the code, and the gotchas a future session needs.

Not every project needs every file — create what the project actually has. The skills degrade gracefully:
if a doc is missing, read the code and (if the knowledge is worth keeping) create the smallest doc for it.

## Doc maintenance

After meaningful work, ask: *did this create knowledge a future session will need?* If yes, update the
**smallest** relevant doc — feature behavior → `docs/features/*`; architecture choice →
a new `docs/decisions/*`; a convention → the matching `docs/*/conventions.md`; what's now built →
`docs/progress/state.md`. Do not update docs for trivial changes, and never dump source or API responses.

## Adopting the kit in a new project

1. Install the plugin (see the repo README) so `/ai-eng:*` skills are available.
2. Copy `templates/CLAUDE.md.template` → your repo's `CLAUDE.md` and fill in the placeholders, and copy
   `templates/docs/` → your repo's `docs/` and fill each file from your actual code (or run
   `scripts/init-project.sh`).
3. See `examples/hms/` for a fully worked instance (a multi-repo NestJS + Next.js product) to copy the
   shape and depth from.
