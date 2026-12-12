---
name: grill
description: Interview the user relentlessly, in rounds, until every open decision about a piece of work is settled and nothing is silently assumed. Maps the request as a design tree, asks the whole frontier of answerable questions each round with a recommended answer for each, looks facts up instead of asking, and stops only on a confirmed shared understanding. Use when the user says grill me, ask me everything, interview me, or before a ticket, feature, epic, triage or project setup that leaves decisions open. Other kit skills run it as their question step.
license: MIT
---

# Grill

Interview the user until you reach a **shared understanding**. Map the request as a **design tree**:
every decision branches into the decisions that hang off it ("multi-tenant?" → "what is the tenant
key?" → "where does it come from on each request?").

**Project playbook.** If the project has `docs/kit/grill.md` (or the folder the `playbooks` Kit
setting names), read it first: its defaults and house rules win over this file's.

## Method

1. **Seed the tree** from the calling skill's checklist (setup's question bank, a ticket's sections,
   an epic's question bank) or, when the user invoked this skill directly, from the request itself:
   scope, behaviour, edge cases, data, UI, rollout, out of scope.
2. **Find facts yourself.** A question that a file, the docs, an issue, the git history or a quick
   command can answer is not a question for the user: look it up (send a sub-agent for a wide search
   when your tool has one). A running lookup only blocks the questions downstream of it; ask the rest.
3. **Ask the frontier.** The frontier is every decision whose prerequisites are settled: what you can
   ask *now* without guessing an answer you haven't heard. Ask the whole frontier in one round. A
   question that depends on another question still open in this round waits for a later round.
4. **Recommend.** Every question carries your recommended answer, drawn from the code, the docs or
   common practice, and is worded so "yes" accepts it.
5. **Wait**, then recompute. Each answer reshapes the tree: settled decisions push the frontier out
   and unblock what hung off them. Follow free-text or surprising answers as given; re-ask only what
   is truly ambiguous. If an answer contradicts the code ("we use Jest" but only Vitest is
   installed), say so and ask which is true.
6. **Stop** when the frontier is empty: every branch visited, nothing assumed silently. Show a short
   recap (decision → answer) and ask the user to confirm it. Act on nothing (no file, no ticket, no
   code) until they do.

## Format

Use the environment's multiple-choice question tool when it has one (one decision per question,
recommended option first and marked as such, at most four questions per call). Otherwise ask in chat:

```
**Q1 – <short title>**: <the question; list the choices when there are some>
→ Recommended: <your answer>

**Q2 – <short title>**: …
→ Recommended: …
```

## Rules

- **Relentless, not repetitive.** Ask everything that is open; never ask what the request, the code,
  the docs or an earlier answer already settled. A request that leaves nothing to decide gets one
  line ("Nothing is open; shall I go ahead?") instead of a round.
- Use the project's real names: its repos, folders, scripts, screens and entities.
- Every question accepts "skip" or "you decide": use the recommendation and say which one you used.
- Put the project's boundaries (from its `AGENTS.md`) on the tree whenever the request comes near
  one, such as permissions, tenancy, a new service or a new dependency.
- Keep a visible tally when the tree is large ("round 3 · 9 decisions settled · 4 open").
