---
name: hms-release
description: Open the release PR that promotes develop to main in every HMS repo that has unreleased changes (base main, compare develop), with a detailed body covering the resolved tickets, the included PRs, migrations and deploy notes. Skips repos with nothing to release. Use when the user says release, promote develop to main, create the main PR, or "check and create PR base main compare develop".
argument-hint: [repo names, default: all repos with changes]
allowed-tools: Read, Write, Bash(bash .claude/skills/hms-release/release.sh*), Bash(git -C *), Bash(gh pr create *), Bash(gh pr edit *), Bash(gh pr view *), Bash(gh pr list *), Bash(gh pr checks *), Bash(gh issue view *)
---

# HMS release

Promote `develop` to `main`: **base `main`, head `develop`**, one PR per repo, only for repos that
have changes. This is the one PR in HMS that targets `main` (everything else targets `develop`).
Never merge it, never force-push, never open it as a draft, **no AI attribution** (AGENTS.md rule 9).

## 1. Gather the facts

`bash .claude/skills/hms-release/release.sh $ARGUMENTS`

Per repo it prints: the open release PR (if any), the PRs merged into `develop` since the last
release with the issues each names (`Closes` / `Part of`), the state of those issues, new migrations,
`.env.example` and dependency changes, and anything on `main` that `develop` is missing.
**`no changes` → skip that repo and say so.** Nothing to release anywhere → report that and stop.

- **On main but not in develop** is normal after a release merge commit; list it only when it is a
  real commit (a hotfix pushed straight to `main`): tell the user it must be merged back into `develop`.
- **Commits without a PR** went straight to `develop`: include them in the body by subject.
- Read a PR's body (`gh pr view <n> --repo appzad-org/<repo>`) when its title alone doesn't say what
  changed, or to get its **Tests** and **Details**. Don't invent what you haven't read.

## 2. Work out the tickets

Issues always live in `appzad-org/backend`, whichever repo the PR is in.

- **Resolved:** an issue the included PRs *complete* (`Closes …`, or every `Part of` PR for it is in
  this release or already on `main`). Put `Closes appzad-org/backend#<n>` in the body so it closes when
  the release merges (a PR into `develop` never auto-closes; the merge into `main` does). Already
  `CLOSED` per the script → list it as resolved, no keyword needed.
- **Partly done:** `Part of #<n>` stays open. Say what remains. Never `Closes` it.
- **Paired repos:** an issue that spans backend and webapp is closed from the *later-deployed* PR
  (the webapp one) and referenced as `Part of` in the other, same as the feature PRs did.

## 3. Write the body (per repo, scratch file in the scratchpad)

```
## What
<1–3 lines: what this release gives users, in plain terms>

## Resolved tickets
- appzad-org/backend#<n> — <issue title> (closed) · Closes appzad-org/backend#<n>
  - <what part this repo shipped, and what is still open, if partial>

## Included PRs
- appzad-org/<repo>#<n> — <PR title>
- <hash> <subject> (direct commit, no PR)

## Details
- <API/UI/behavior changes, grouped by PR, one bullet each; file or endpoint names where useful>

## Deploy notes
- Migrations: `<folder>` … **run `npx prisma migrate deploy`** (omit the section when none)
- New env vars / dependency changes (from the script), or "none"
- Deploy order: <backend first when the webapp needs a new endpoint>

## Tests
- <what each PR verified, from their bodies; CI result for this PR once it has run>

Pairs with <other repo's release PR URL>.
```

Leave out any section that is empty (a docs/CI-only release needs just **What**, **Included PRs**).
Title: `Release: <headline> (<theme>)`, e.g. `Release: dashboard date range, patient age/DOB (PAT ids)`.
Add `— resolves appzad-org/backend#<n>` only when a ticket is the point of the release.

## 4. Create

- **No open release PR:** `gh pr create --repo appzad-org/<repo> --base main --head develop
  --title "<title>" --body-file <file>`.
- **One is already open** (the script shows its URL): don't open a second; refresh it with
  `gh pr edit <n> --repo appzad-org/<repo> --body-file <file>` and say so.
- Create backend first, then the others. Once all URLs exist, add "Pairs with <url>" to each via
  `gh pr edit --body-file` (rewrite the file, don't drop the rest of the body).

## 5. Report

Per repo: PR URL (or "no changes, skipped"), commits and PRs included, tickets that will close,
migrations or deploy-order notes, `gh pr checks <n>` read once. Remind the user: **merge backend
first**, then run `migrate deploy`, then merge the others; `/hms-sync` afterwards puts every local
repo back on the updated branches.
