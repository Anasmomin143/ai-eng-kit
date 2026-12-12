# The usage guide setup ends with

Write it for **this** project: its real feature names, repos and commands in every example, and only
the skills its settings make useful (no `release` row without `release.branch`, no `dev` row without
`dev.*` keys, no `seo` row without `seo.url`, no `seed` row without a seed command). Keep it to one screen. Show it in the reply, and save the same text as the "How we use
the kit" section of `docs/development/workflow.md`.

## Shape

```markdown
## How we use the kit

Ask in plain words, or invoke a skill by name (<the invocation form for the tools this team uses:
the plugin's slash command in Claude Code, a dollar sign plus the name in Codex>). The agent reads
AGENTS.md first, then only the docs a task needs.

| Say | Skill | What happens here |
|---|---|---|
| "Add <a real feature idea for this product>" | feature | routes context, plans, implements to our conventions, runs `<verify command>`, reviews, updates docs |
| "<a real endpoint or page> returns 500" | debug | symptom → root cause → minimal fix → verified |
| "Review my changes" | review | the quality gates, including <the tenancy/isolation rule> |
| "Ship it" | ship | branch `<prefix><slug>` off `<base-branch>`, verify, commit, <draft> PR(s) into `<base-branch>` |
| "Write the team update" | announce | short message with PR links and check status |
| "Where does the project stand?" | status | syncs <repos> to `<base-branch>`, reports built vs planned |
| "Start the app" | dev | <server list with ports>, preflight first |
| "Raise a ticket for <a real gap>" | ticket | a detailed issue in `<tickets.repo>` |
| "Release" | release | promote PR `<base-branch>` → `<release.branch>` per repo |
| "Refresh the docs" | docs-sync | catches `docs/` up with merged work |
| "Update the kit" | kit-update | pulls the latest kit skills |
| "Plan the <real module> module" | epic | grills you, then files a tracker + one-owner sub-issues in `<tickets.repo>` |
| "Resolve epic #<n>" | epic-resolve | builds the epic's parts one by one or a wave in parallel, ships each on your yes |
| "Triage these smoke-test notes: …" | triage | traces and classifies every point, files a tracker + children; never fixes |
| "Grill me on <an idea>" | grill | asks every open question, round by round, until nothing is assumed |
| "Sync everything" | sync | pulls every repo to `<base-branch>`, flags stranded merges |
| "Screenshot <a real page>" | screenshot | <widths> (+ dark) captures, optionally on a PR |
| "Seed demo data" | seed | `<seed command>` against the local database only |
| "Modernization audit" | modernize | legacy web patterns vs `<ui.browser-floor>`, report only |
| "SEO check" | seo | checks `<seo.url>`, files one ticket on a yes |
| "KT me as a <role>" | kt | writes `<kt.dir>/<role>.md`: product, architecture with a traced request, code map, how we work — sized to your time |
| "Re-run setup" | setup | re-tunes the Kit settings and playbooks when the workflow changes |

Typical loop: ticket → feature → review → ship → announce. Big work: epic → epic-resolve. After a
QA pass: triage. Weekly: status → docs-sync.

**Playbooks:** each skill reads `docs/kit/<skill>.md` first — that is where this project's specifics
live. When a convention changes, update the playbook (or say "record that").

**Where things live:** rules in `AGENTS.md` (edit it, never the shims), workflow choices in its
`Kit settings` block, knowledge in `docs/`. Code beats docs: when they disagree, the agent fixes the
doc and says so.

**Tips**
- Name the area ("in billing, …") and the agent reads less and answers faster.
- Big change? Ask for the plan first ("plan, don't code yet").
- New convention or decision? Say "record that": it goes in the right doc.
```

## Then tell the user, briefly

- How to load it: start a new agent session in the root so it reads the new `AGENTS.md`. Skills
  installed from a checkout with `--link` pick up kit changes live; plugin installs update with the
  tool's own update command.
- What to try first: one concrete request from the table, using their own feature names.
- What setup did **not** do: anything skipped or deferred, such as docs left for later or a board
  that needs `gh auth refresh -s project`.
