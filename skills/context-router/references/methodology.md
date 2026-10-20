# AI engineering methodology

The method these skills follow. It is deliberately project-agnostic and harness-agnostic: it relies on a
small **`docs/` convention** (below) that each project fills in, so the same skills work across codebases
and across coding agents.

## The loop

```
Request → route context → inspect actual code → plan → implement
        → verify (build/lint/typecheck/tests, proportional to risk)
        → review (quality gates) → update only affected docs → report
```

## Principles

- **Inspect before modifying; reuse before creating; make the smallest change that works.**
- **Code is the source of truth.** When a doc disagrees with the code, fix the doc and say so.
- **Minimum context.** Load the entry file + only the files the task needs. Never read a whole repo,
  never re-summarize the whole project, never duplicate source into docs.
- **Progressive disclosure.** Start small; pull a detail doc only when the task reaches it.
- **Tests proportional to risk.** Cover security-sensitive and correctness-critical behavior; don't pad.
- **No speculative features, premature abstractions, or silent architecture changes.** If a request
  conflicts with a stated project boundary or security rule, stop and explain.

## The `docs/` convention (what makes this portable)

A project adopting this kit keeps a compact, decision/index-oriented knowledge base at its root:

```
AGENTS.md                      # the entry file: small, stable (purpose, boundaries, commands, rules, DoD)
CLAUDE.md / GEMINI.md          # one-line shims that import AGENTS.md, for tools that look for their own file
docs/
├── architecture/overview.md   # topology, request pipeline, cross-cutting concerns (points to files)
├── domain/model.md            # entities, relationships, invariants
├── api/conventions.md         # endpoint/contract shape, errors, validation
├── database/conventions.md    # schema/migration/query conventions, gotchas
├── frontend/conventions.md    # UI patterns, data-fetch/mutation pattern, state handling
├── features/<feature>.md      # per-feature behavior + file pointers
├── decisions/NNNN-*.md        # numbered decision records (why, not how)
├── progress/state.md          # what's built vs planned; follow-ups
└── development/workflow.md     # how these skills work in THIS project; tooling posture
```

**One entry file, every agent.** `AGENTS.md` is the instruction file most coding agents read natively.
Tools that look for their own filename get a one-line shim that imports it, so there is exactly one place
to edit. A project that already keeps its instructions in `CLAUDE.md` or `GEMINI.md` still works — the
skills read whichever entry file exists.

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

1. Make the skills available to your agent (see the kit's README — a plugin/extension where the tool has
   one, otherwise the skills copied into the tool's skills directory).
2. Ask the agent to **set up the kit** (the `setup` skill). It scans the project, asks about what it
   can't detect, then writes `AGENTS.md` with its `Kit settings` block, the `CLAUDE.md` / `GEMINI.md`
   shims, and the `docs/` it needs. By hand instead: the kit's `scripts/init-project.sh` copies the
   blank scaffold, which you fill in from your actual code.
3. See the kit repo's `examples/` folder for a fully worked instance (a multi-repo web product) to
   copy the shape and depth from.
