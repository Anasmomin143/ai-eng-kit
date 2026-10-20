---
name: announce
description: Write a short, plain team update (chat-message style) about work that just shipped, with PR links and check status. Use when the user asks for a message, update, or announcement about PRs or a finished feature.
license: MIT
compatibility: Uses the GitHub CLI (gh) to look up PRs and check status. Without it, works from the PR links the user provides.
allowed-tools: Bash(gh pr view *), Bash(gh pr list *), Bash(gh pr checks *), Bash(gh pr ready *)
---

# Announce

Write a message the user can paste. **Output only; never send it anywhere.**

If the project's `Kit settings` set `announce.ready: true`, first take the PRs out of draft
(`gh pr ready <n> --repo <owner/repo>`): announcing means they're ready for the team. Otherwise leave
their state alone.

## Gather

The PRs from this session, or those the user named when invoking this skill; otherwise the user's open
PRs (`gh pr list --author @me --state open`, per repo). Get real check states with `gh pr checks`; don't
guess. If `gh` isn't available, use only the PR links and status the user gives you, and say the check
status is unverified.

## Write

- 4–7 short lines, plain text: no emojis, headers, or bold (unless the user's past messages use them).
- Line 1: what shipped, in user terms.
- 1–2 lines: what it does, no internals.
- One line per PR: `<Repo>: <url>`.
- Status: draft/ready and whether checks pass (say so if failing or pending).
- A light closing ask.

Put it in a plain block for easy copying. Offer a shorter or more formal version in one line; don't
write variants unasked.
