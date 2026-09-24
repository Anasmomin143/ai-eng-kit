---
name: hms-announce
description: Write a short, plain team update (WhatsApp/Slack style) about HMS work that just shipped, with the PR links. Use when the user asks for a message, update, or announcement to send the team about PRs or a finished feature.
argument-hint: [what shipped, or PR numbers]
allowed-tools: Bash(gh pr view *), Bash(gh pr list *), Bash(gh pr checks *)
---

# HMS announce

Write a message the user can paste. **Output only; never send it anywhere.**

## Gather

The PRs from this session, or the ones named in $ARGUMENTS. If neither, list the user's open PRs:
`gh pr list --repo appzad-org/backend --author @me --state open` (same for `webapp`). For each PR,
`gh pr checks <n> --repo appzad-org/<repo>` gives the check state. Don't guess check results.

## Write (house style)

- 4–7 short lines, plain text. **No emojis, no markdown headers, no bold.**
- Line 1: what shipped, in user terms ("Configuration page is done and up as PRs.").
- 1–2 lines: what it does / what changed, no internals.
- One line per PR: `Backend: <url>` / `Webapp: <url>`.
- Status line: draft or ready, and whether checks pass ("Both are draft PRs with tests, all checks
  passing."). If a check failed or is pending, say so.
- Close with a light ask ("Have a look when you get a chance.").

Put the message in a plain block so it's easy to copy. Offer a shorter or more formal version in one
line. Don't write the variants unless asked.
