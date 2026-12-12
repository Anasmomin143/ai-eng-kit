---
name: release
description: Open the release PR that promotes the integration branch to the release branch (e.g. develop to main) in every repo with unreleased changes, with a detailed body covering resolved tickets, included PRs, migrations and deploy notes. Skips repos with nothing to release. Use when the user says release, promote develop to main, create the release PR, or "check and create PR base main compare develop".
license: MIT
compatibility: Requires git and bash; opening the PRs needs the GitHub CLI (gh) signed in. Only for projects whose Kit settings set release.branch; without it the skill explains there is no promote flow.
allowed-tools: Read, Write, Bash(bash *release/scripts/release.sh*), Bash(git -C *), Bash(gh pr create *), Bash(gh pr edit *), Bash(gh pr view *), Bash(gh pr list *), Bash(gh pr checks *), Bash(gh issue view *)
---

# Release

**Project playbook.** If the project has `docs/kit/release.md` (or the folder the `playbooks` Kit
setting names), read it first: it is this skill tailored to the project by the `setup` skill, and
its steps, paths, commands and rules win over this file's defaults where they differ.

Promote the project's **base branch** to its **release branch**, one PR per repo, only for repos with
changes. From the `Kit settings` block in the entry file (`AGENTS.md`, or `CLAUDE.md` / `GEMINI.md`):
`base-branch` (and `base-branch.<repo>`) is the PR's head, `release.branch` its base,
`release.draft` whether it opens as a draft (default no), `release.order` the merge and deploy order,
and `tickets.repo` where issue numbers live. Follow `attribution` (default `none`: no AI attribution
lines). Never merge, never force-push.

## 1. Gather the facts (one call)

```
bash <skill-dir>/scripts/release.sh [repo...]
```

`<skill-dir>` is this `SKILL.md`'s folder: [scripts/release.sh](scripts/release.sh). Run it from the
project root. It exits 2 with "no release flow" when `release.branch` isn't set: tell the user, and
offer to add it if they do promote branches.

Per repo it prints: the open release PR (if any), PRs merged since the last release with the issues
each names (`Closes` / `Fixes` / `Part of`), squash-merged PRs, commits without a PR, those issues'
states, new migrations, env-example and dependency changes, and anything on the release branch the
base branch is missing.

- `no changes` → skip that repo and say so. Nothing anywhere → report that and stop.
- **On the release branch but not the base** is normal after a merge commit. List it only when it's a
  real commit (a hotfix pushed straight to the release branch): it must be merged back.
- Read a PR's body (`gh pr view <n> --repo <owner/repo>`) when its title alone doesn't say what changed,
  or to pick up its tests and details. Don't invent what you haven't read.

## 2. Work out the tickets

- **Resolved:** an issue the included PRs *complete* (`Closes …`, or every `Part of` PR for it is in this
  release or already released). Put `Closes <owner/repo>#<n>` in the body so it closes when the release
  merges (a PR into a non-default branch doesn't auto-close issues; the merge into the default one
  does). Already `CLOSED` → list it, no keyword needed.
- **Partly done:** `Part of #<n>` stays open. Say what remains. Never `Closes` it.
- **Spanning repos:** close it from the PR of the repo deployed last; reference it as `Part of` in the
  others.

## 3. Write the body (per repo, scratch file)

Use [references/body.md](references/body.md). Leave out empty sections: a docs-only release needs
only **What** and **Included PRs**. Title: `Release: <headline> (<theme>)`.

## 4. Create

- **No open release PR:** `gh pr create --repo <owner/repo> --base <release.branch> --head
  <base-branch> --title "<title>" --body-file <file>` (add `--draft` when `release.draft: true`).
- **One is already open:** don't open a second. Refresh it with `gh pr edit <n> --repo <owner/repo>
  --body-file <file>` and say so.
- Create in `release.order`. Once all URLs exist, add "Pairs with <url>" to each with
  `gh pr edit --body-file` (rewrite the file, don't drop the rest of the body).

## 5. Report

Per repo: PR URL (or "no changes, skipped"), the PRs and commits included, the tickets that will
close, migrations and deploy-order notes, and `gh pr checks <n>` read once. Remind the user of the
merge order (`release.order`, or server before the clients that call it), to apply migrations after
the server merges, and that the `status` skill puts every local repo back on the updated branches.
