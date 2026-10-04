---
name: hms-announce
description: Mark finished HMS PRs ready to test (out of draft, Ready to test on the board) and write a short, plain team update (WhatsApp/Slack style) with the PR links. Use when the user asks for a message, update, or announcement to send the team about PRs or a finished feature.
argument-hint: [what shipped, or PR numbers]
allowed-tools: Bash(gh pr view *), Bash(gh pr list *), Bash(gh pr checks *), Bash(gh pr ready *), Bash(bash .claude/skills/hms-ticket/status.sh*)
---

# HMS announce

Mark the PRs ready to test, then write a message the user can paste. **The message is output only;
never send it anywhere.** The only things this skill changes are the PRs' draft state and the board
status.

## Gather

The PRs from this session, or the ones named in $ARGUMENTS. If neither, list the user's open PRs:
`gh pr list --repo appzad-org/backend --author @me --state open` (same for `webapp`). For each PR,
`gh pr checks <n> --repo appzad-org/<repo>` gives the check state. Don't guess check results.

## Mark ready to test

For each PR:

- **All checks pass:** `gh pr ready <n> --repo appzad-org/<repo>` (skip if it's already out of draft),
  then `bash .claude/skills/hms-ticket/status.sh "Ready to test" <ref>`. The ref is the issue the work
  came from: the one from this session, else the one in the PR body's `Closes` / `Part of` line
  (`gh pr view <n> --json body`). No issue → the PR's own URL. Paired PRs share one issue: set it once.
- **A check failed or is pending:** leave the PR in draft and its status as it is. Tell the user which
  check, and ask whether to announce anyway.
- `needs: gh auth refresh -s project` from the script: report it; the PRs are still marked ready.

## Write (house style)

- 4–7 short lines, plain text. **No emojis, no markdown headers, no bold.**
- Line 1: what shipped, in user terms ("Configuration page is done and up as PRs.").
- 1–2 lines: what it does / what changed, no internals.
- One line per PR: `Backend: <url>` / `Webapp: <url>`.
- Status line: ready to test and whether checks pass ("Both PRs are ready to test, all checks
  passing."). If a PR stayed in draft because a check failed or is pending, say so.
- Close with a light ask ("Have a look when you get a chance.").

Put the message in a plain block so it's easy to copy. Offer a shorter or more formal version in one
line. Don't write the variants unless asked.
