---
name: epic
description: Plan a new module or large feature from whatever reference material the user brings (an old app's API calls and responses, screenshots, sample documents, an old repo, notes), grill the user on every open decision, then file a tracker issue plus one-owner sub-issues linked under it, with "blocked by" links for hard waits and everything on the project board. Use when the user says plan this module, make an epic, tracker with sub-issues, or pastes reference material for a new module and wants questions asked before tickets.
license: MIT
compatibility: Filing needs the GitHub CLI (gh) signed in (sub-issues and blocked-by links use the GitHub REST API); the board also needs the "project" scope. Without gh it stops at the drafts.
allowed-tools: Read, Grep, Glob, Write, Edit, Bash(gh issue view *), Bash(gh issue list *), Bash(gh api *), Bash(bash *epic/scripts/file-bundle.sh*), Bash(bash *epic/scripts/board.sh*), Bash(mkdir *)
---

# Epic: reference material → questions → tracker + sub-issues

Input: a module name plus whatever the user pasted or pointed at. Reference material (an old app, a
competitor's screens, sample documents) is a source of **screens, fields and rules only**: this
project's own model and conventions win. Say where you depart from the reference, and why.

Output: one tracker issue plus N sub-issues (**one owner each**, who builds the part end to end),
linked as GitHub sub-issues, with "blocked by" links where a part has a hard wait, on the board.

**Project playbook.** If the project has `docs/kit/epic.md` (or the folder the `playbooks` Kit
setting names), read it first: its question defaults, split rules and team logins win over the
defaults here.

Settings used (from the entry file's `Kit settings`): `tickets.repo` (where the bundle is filed;
ask when it is `per-repo`), `tickets.labels`, `tickets.priority`, `tickets.priority-prefix`,
`tickets.board`, `tickets.owners` (the team's GitHub logins), `tickets.owners-required`, and
`drafts.dir` (default `.kit/drafts`).

## 1. Research (before any question)

Keep a task list. Read only what the questions will need:

- **Scope:** `context-router` for the module's area; `docs/progress/state.md` and any roadmap the
  entry file names (is this planned now, or later and needing a decision record?); the nearest
  `docs/features/*.md` (the module it extends and the one whose patterns it should copy).
- **What to reuse:** the project's existing patterns for whatever the module needs — numbering,
  pickers and search, lookup lists, documents and exports, permissions, navigation, settings pages.
  Name the real files.
- **The reference material:** list every endpoint, field, choice list, rule (uniqueness, status
  flow, limits) and side effect (messages, counters). Mark each keep, rename or drop under this
  project's conventions (`docs/api/conventions.md`, `docs/database/conventions.md`).

Summarise the findings in a few lines (what exists, what's missing, where the reference and this
project differ).

## 2. Grill

Run the `grill` skill's interview, seeded from
[references/questions.md](references/questions.md) in order. **Skip every question the code, the docs
or the user's notes already answer**; the bank's defaults (and the playbook's) become the
recommendations. Usually 5–8 rounds. The last round is always the split, owners, waits and
priorities:

- **Default split:** one sub-issue per part (setup/config, main flow, documents/reports, side
  features). The first part carries the decision record, the single schema migration with every new
  table, and any permission changes, so later parts never edit those shared files at the same time.
- **One owner per sub-issue** (from `tickets.owners` when set; confirm each login). Order the parts
  in **waves** so a part that edits another part's files waits for it to merge.
- **Hard waits become "blocked by" links** (rules in [references/templates.md](references/templates.md)).
- **Priority** per sub-issue when `tickets.priority` is `required`; the tracker takes the highest.

## 3. Draft

Write the bodies to `<drafts.dir>/<slug>/` (not committed) using
[references/templates.md](references/templates.md): `00-tracker.md` (decisions table, sub-issue list,
wave table, conflict rules, UI and design, epic-level acceptance criteria, out of scope) and
`01-<part>.md` … one per sub-issue (Summary, Current behavior with real `file:line`, Expected
behavior, one section per layer, Design, Acceptance criteria, Out of scope).

**UI parts** follow the ticket skill's design rules: a reference screen for every new screen,
wireframes with sample data, components and variants, exact strings, every state, narrow-screen
layout. Then do a UI pass over all drafts: every named component, prop and size exists (or the part
adds it), one primary action per screen, an action keeps one name from button to toast.

Rules: each sub-issue is self-contained enough to build from; the project's isolation rule and
status codes are spelled out; sub-issues refer to each other as `{{1}}`, `{{2}}` … and to the tracker
as `{{T}}`; a part's `blocked-by:` header matches its wave sentence; no AI attribution.

Show the user the tracker draft and a short recap of the decisions. **File only after a yes.**

## 4. File

```bash
bash <skill-dir>/scripts/file-bundle.sh --dry-run <drafts.dir>/<slug>   # check headers, placeholders, waits
bash <skill-dir>/scripts/file-bundle.sh <drafts.dir>/<slug>             # create, link, block, board
```

`<skill-dir>` is this `SKILL.md`'s folder: [scripts/file-bundle.sh](scripts/file-bundle.sh). Add
`--repo owner/name` when `tickets.repo` is `per-repo`, and `--root <project root>` when you are not
running from it. The script creates the tracker and sub-issues (label from the header, plus the
priority label), replaces the placeholders, links each sub-issue under the tracker, adds the
blocked-by links, puts everything on the board, and writes `created.txt`.

**Later changes** (an owner swap, a reworded body): edit the drafts and run with `--update`. It never
removes a blocked-by link: when a wait is dropped, remove the link on the issue page. A missing
`project` scope is reported (`gh auth refresh -s project`) and blocks nothing.

## 5. Report

The tracker link, one line per sub-issue (number, owner, priority, part, what it is blocked by), and
whether everything reached the board. Offer `epic-resolve` to build the parts, `announce` for a team
message, or `feature` on the first sub-issue.
