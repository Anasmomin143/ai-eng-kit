---
name: triage
description: Turn smoke-test notes, QA findings, review comments or any list of issues into one parent tracking ticket plus child tickets — one child clubbing every minor point, one child per major point — after tracing each point in the code, classifying it, and grilling the user on every open question and on owners. Files the bundle linked as sub-issues, assigned, with blocked-by links and on the board. Never fixes anything. Use when the user pastes a list of findings and asks to triage them or turn them into tickets.
license: MIT
compatibility: Filing needs the GitHub CLI (gh) signed in; the board also needs the "project" scope. Without gh it stops at the drafts.
allowed-tools: Read, Grep, Glob, Write, Bash(gh issue view *), Bash(gh issue list *), Bash(gh api *), Bash(bash *triage/scripts/file-bundle.sh*), Bash(bash *triage/scripts/board.sh*), Bash(mkdir *)
---

# Triage: a list of findings → tracker + assigned child tickets

The input is the user's list (numbered or not) and the area it is about. Some points are tiny, some
large, some vague. This skill **never fixes anything**: no code edits, migrations or branches, even for
a one-line fix.

**Project playbook.** If the project has `docs/kit/triage.md` (or the folder the `playbooks` Kit
setting names), read it first: its classification rules, owners and defaults win over this file.

Settings used: `tickets.repo` (ask when `per-repo`), `tickets.labels`, `tickets.priority`,
`tickets.priority-prefix`, `tickets.board`, `tickets.owners`, `tickets.owners-required`,
`drafts.dir` (default `.kit/drafts`). Keep a task list.

## 1. Read every point

Keep the user's numbering (start at 0 if they did). Restate each point in one plain line. A point too
vague to build from ("make the flow simple") is **unclear**: it is asked about in step 4, never
guessed into a ticket.

## 2. Trace each point (read only)

Use `context-router` for the area, then read just enough per point to know what a fix touches: the
screen and its `file:line`; the endpoint, validation and service behind it; whether the schema must
change; for a bug, the likely cause when it is visible without running anything ("not reproduced
yet" otherwise). For a UI point, find its **reference screen** (the existing screen it should look
and behave like) and check the components a fix would use exist.

Check open tickets: `gh issue list --repo <repo> --state open --search "<words>"`. A point already
ticketed is reported with its link, not filed again.

## 3. Classify

**Major — its own child ticket** — when at least one holds:
- a schema change, a new table or column, or new stored data;
- a new or changed API contract;
- money, stock, numbering or other integrity-critical logic;
- a new flow, or linking two modules;
- a new document or print format;
- permissions or tenant isolation;
- a bug whose cause is unknown or lies in backend logic;
- more than ~3 files of real logic, or design work that needs its own wireframes.

**Minor — clubbed into one child ticket** — everything else: display and formatting, ordering,
input behaviour (masks, trimming, clearing a dependent field), making a field optional with a
default, a small bug with a visible local cause. When unsure: buildable and reviewable in under a day
with no schema change → minor.

Group related major points (a shared schema change, a flow that must ship in order) into one child.
If the findings are really a new module, suggest the `epic` skill instead.

Show the table: `# | point | class | why` (the traced reason).

## 4. Grill (every point, then owners)

Run the `grill` skill's interview. Each point is a branch of the tree; a point usually needs 1–3
questions:

- **Unclear point:** what it means (2–4 likely readings as options).
- **Exact behaviour:** formats, where it applies, defaults and where they're saved, what happens to
  existing data.
- **Edge cases:** what else changes with it (clear the cart too? existing rows too?).
- **Major points:** scope, the main design choice, one ticket or split.
- **Design (every UI point):** where it sits, component and variant, exact words, loading, empty and
  error states, narrow-screen layout. Recommend the reference screen's choice.
- **Final round:** one owner per child (from `tickets.owners` when set; never guess a login), and each
  child's priority when the project uses priorities (the minor child is usually low).

Never ask what the code or the note already answers; say in one line what you assumed instead. After
the last round, show a recap (point → class → decisions) before drafting.

## 5. Draft

Write the bundle to `<drafts.dir>/<yyyy-mm-dd>-<area>/` using
[references/templates.md](references/templates.md) (same headers and `{{T}}` / `{{N}}` placeholders):

- **`00-tracker.md`**: one parent for the batch — summary, every point with its class and decisions,
  the child list, owners, order and waits, batch acceptance criteria, out of scope. It says the
  details live in its children.
- **`01-minor.md`** (only when there are minor points): title `<Area>: fixes from <source>
  (<date>)`; a one-line summary listing the points; then one `### <n>. <point>` per point with
  **Current** (`file:line`), **Expected** (exact behaviour and strings), one line per layer touched,
  and for UI points a **Design** cut to size (reference screen, components, strings, states, a
  before → after sketch when the layout changes). Acceptance criteria: one checkbox per point plus
  the project's verify command.
- **`NN-<slug>.md`**: one per major point or group, in the ticket skill's full template, saying where
  it came from ("Found in the <area> smoke test on <date>, point <n>").

Do the UI pass (components exist, one primary action per screen, one name per action from button to
toast). No AI attribution. Show the tracker, the child list (title, points, class, owner, priority,
label) and the drafts. **File only after the user confirms.** Never file a tracker with no actionable
child.

## 6. File

```bash
bash <skill-dir>/scripts/file-bundle.sh --dry-run <drafts.dir>/<date>-<area>
bash <skill-dir>/scripts/file-bundle.sh <drafts.dir>/<date>-<area>
```

`<skill-dir>` is this `SKILL.md`'s folder: [scripts/file-bundle.sh](scripts/file-bundle.sh) (add
`--repo owner/name` when `tickets.repo` is `per-repo`). It files the parent and children, assigns
owners, replaces placeholders, links the children under the parent, adds blocked-by links, boards
them and writes `created.txt`. Don't file the issues one by one: that would miss the links.

## 7. Report

A table: each point → child issue link, class, owner, priority, blocked by. Say whether everything
was linked and boarded, and list any point left out (unclear and unanswered, or already ticketed,
with its link). Offer `feature` on the first child, `epic-resolve` on the tracker, or `announce`.
