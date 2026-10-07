---
name: hms-ticket
description: Write and create an HMS GitHub issue (ticket) with all the detail a developer needs, always in appzad-org/backend whichever repos the work touches (backend, webapp, or both). Use when the user asks to create, raise, file, or write a ticket or issue for an HMS bug or feature.
argument-hint: <what the ticket is about>
allowed-tools: Read, Grep, Glob, Bash(gh issue create *), Bash(gh issue view *), Bash(gh issue list *), Bash(bash .claude/skills/hms-ticket/status.sh*)
---

# HMS ticket

Ticket: **$ARGUMENTS**

**Every HMS ticket goes in `appzad-org/backend`**, even a frontend-only one: one place to look, and a
ticket can cover both repos. Never create it in `webapp`.

## 1. Check it isn't already a ticket

`gh issue list --repo appzad-org/backend --state open --search "<key words>"`. If one matches, show it
and ask whether to add to it instead.

## 2. Ground it in the code

Use `hms-context` to load only the files involved, then read them. "Current behavior" names real
`file:line`s and the actual flow, as backend#53 does. Don't guess; if something isn't traced yet
(e.g. a bug not reproduced), say so in the ticket.

## 3. Draft (house template)

Title: plain and specific, no prefix (e.g. "Book Appointment: search patient first, then appointment
form"). Label: `bug` or `enhancement`.

```
## Summary
<1–3 lines: what and why, in user terms>

## Current behavior
<what happens today, with file:line pointers>

## Expected behavior
<what should happen; numbered when there are several parts>

## Backend
<endpoints, DTO/validation, service rules, migration; tenant isolation (organizationId filter, no
client organization_id) and status codes. "No change" when untouched.>

## Frontend
<pages/components under app/(hms), components/hms, lib/; UX states (loading, empty, error, success).
"No change" when untouched.>

## Acceptance criteria
- [ ] <checkable outcome, one per line; include the main error path; hms-ship comments which ones the shipped work meets>

## Out of scope
<what this ticket deliberately doesn't do>
```

Respect the V1 boundary (AGENTS.md): a ticket asking for roles, permissions, or RLS gets flagged to the
user, not written as-is. No AI attribution in the title or body.

## 4. Confirm, then create

Show the title, label and body, and **create only after the user says yes**. Write the body to a file
in the scratchpad, then:
`gh issue create --repo appzad-org/backend --title "<title>" --label <bug|enhancement> --body-file <file>`

## 5. Put it on the board

`bash .claude/skills/hms-ticket/status.sh - <issue URL>`: adds it to the team's Project board with the
board's default status. It moves to *In progress* when someone picks it up (`hms-feature` /
`hms-debug`). If the script says `needs: gh auth refresh -s project`, tell the user; the ticket itself
is still created.

## 6. Report

The issue URL, its label, and whether it reached the board. Offer `/hms-feature <issue>` (or
`/hms-debug <issue>` for a bug) to start on it.
