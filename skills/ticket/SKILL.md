---
name: ticket
description: Write and create a GitHub issue (ticket) with everything a developer needs — current behavior traced to real files, expected behavior, per-repo changes, a Design section for UI work, acceptance criteria as checkboxes, and what is out of scope — in the repo the project's settings name, after grilling the user on every open decision. Adds priority labels, "blocked by" links and the project board when the project uses them. Use when the user asks to create, raise, file, or write a ticket or issue for a bug or a feature.
license: MIT
compatibility: Creating the issue needs the GitHub CLI (gh) signed in; adding it to a Project board also needs the "project" scope. Without gh, or when the project tracks work outside GitHub, it drafts the ticket for the user to paste.
allowed-tools: Read, Grep, Glob, Write, Bash(gh issue create *), Bash(gh issue view *), Bash(gh issue list *), Bash(gh label list *), Bash(bash *ticket/scripts/board.sh*), Bash(bash *ticket/scripts/blocked-by.sh*), Bash(git -C * remote get-url *)
---

# Ticket

The ticket is about what the user described when invoking this skill.

**Project playbook.** If the project has `docs/kit/ticket.md` (or the folder the `playbooks` Kit
setting names), read it first: its template additions, labels and house rules win over this file.

## 0. Read the project's ticket settings

From the `Kit settings` block in the entry file (`AGENTS.md`, or `CLAUDE.md` / `GEMINI.md`):

- `tickets`: `github` (default) or `none` (draft only; the team uses another tracker).
- `tickets.repo`: the one `owner/name` every ticket goes in, or `per-repo` (default): the repo the
  work touches. Read its `owner/name` with `git -C <repo> remote get-url origin`. When work spans
  repos under `per-repo`, ask which one should hold it.
- `tickets.labels`: the labels to pick from, bug first then feature (default `bug enhancement`).
- `tickets.priority`: `none` (default) or `required`; with `required` every ticket also gets one of
  `<tickets.priority-prefix>high|medium|low` (prefix default `priority: `). The project's playbook or
  entry file says what each level means; without that, high = blocks a release or a security or
  compliance fix, medium = planned product work (the usual recommendation), low = nice to have.
- `tickets.board`: an `owner/number` Project board, if any.

Respect the entry file's **boundaries**: a ticket asking for something a boundary rules out gets
flagged to the user first, not written as-is.

## 1. Check it isn't already a ticket

`gh issue list --repo <repo> --state open --search "<key words>"`. If one matches, show it and ask
whether to add to that one instead.

## 2. Ground it in the code

Use the `context-router` skill to load only the files involved, then read them. "Current behavior"
names real `file:line`s and the actual flow. Don't guess. If something isn't traced yet (a bug not
reproduced), say so in the ticket.

**UI in the ticket?** Read [references/design.md](references/design.md) and find the existing screen
each new one copies (its reference screen) before drafting.

## 3. Grill

Run the `grill` skill's interview on what the request and the code leave open, seeded from the
template's sections: scope, current vs expected behaviour, each layer's choices, the design (when
there is UI), acceptance criteria, out of scope, and — when the project uses them — the priority and
any hard wait on another open issue. Skip what is already settled. Draft only once the user
confirms the shared understanding.

## 4. Draft

Use [references/template.md](references/template.md). It has one section per layer the work touches,
named after this project's repos, plus `## Design` for UI work. Title: plain and specific, no
prefix. No AI attribution in the title or body when the project's `attribution` setting is `none`
(the default).

## 5. Confirm, then create

Show the title, labels (and priority) and body, and **create only after the user says yes**. Write
the body to a scratch file, then:

```
gh issue create --repo <repo> --title "<title>" --label <label> [--label "<priority label>"] --body-file <file>
```

If a label doesn't exist in that repo (`gh label list`), create the issue without it and say so.
With `tickets: none` or no `gh`, stop here and hand the user the finished text.

**Blocked by (only for a hard wait).** If the ticket cannot start until another *open issue* is fully
merged, add the GitHub link after creating it:

```
bash <skill-dir>/scripts/blocked-by.sh <owner/repo> <new issue number> <blocker> [<blocker> ...]
```

`<skill-dir>` is this `SKILL.md`'s folder: [scripts/blocked-by.sh](scripts/blocked-by.sh). No link
for "runs beside", "whoever merges second rebases", a wait on one PR of an issue, a closed issue, or
a wait that is not an issue (an approval, a deploy).

## 6. Put it on the board (only when `tickets.board` is set)

```
bash <skill-dir>/scripts/board.sh <tickets.board> - <issue URL>
```

[scripts/board.sh](scripts/board.sh) adds it with the board's default status (`-`). If the script
says `needs: gh auth refresh -s project`, tell the user: the ticket itself is still created.

## 7. Report

The issue URL, its labels and priority, what it is blocked by (if anything), and whether it reached
the board. Offer the `feature` skill (or `debug` for a bug) to start on it. The `ship` skill later
comments which acceptance criteria the work meets. Many related tickets at once → the `epic` skill
(a new module) or `triage` (a list of findings) files them as one tracked bundle.
