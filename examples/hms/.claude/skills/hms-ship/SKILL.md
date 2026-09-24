---
name: hms-ship
description: Ship finished HMS work — move it onto a fresh feature branch off origin/main in each repo that changed, commit, push, and open linked draft PRs. Use when the user says ship it, commit and open a PR, create a branch and PR, or "raise PRs" for backend/webapp changes.
argument-hint: <short feature name, e.g. "organization configuration">
allowed-tools: Read, Bash(git -C *), Bash(gh pr create *), Bash(gh pr edit *), Bash(gh pr view *), Bash(gh pr list *), Bash(bash backend/scripts/verify-ci.sh*), Bash(bash webapp/scripts/verify-ci.sh*)
---

# HMS ship

Feature: **$ARGUMENTS**. Slug it for branch names (`feature/<kebab-case>`, e.g.
`feature/organization-configuration`).

Rules (from `CLAUDE.md` rule 9): branch off a **fresh `origin/main`**, PRs are **drafts**, **no AI
attribution** in commits or PR bodies, never merge, never force-push, never `--no-verify`.

## 1. Find what changed

For `backend` and `webapp` (and any other repo the user names):
`git -C <repo> status --porcelain` and `git -C <repo> rev-parse --abbrev-ref HEAD`. Skip clean repos.

## 2. Get onto the right branch (per changed repo)

- **Already on a feature branch whose PR is open and the changes belong to it**
  (`gh pr list --head <branch> --state open`): stay; this becomes another commit on that PR.
- **Otherwise** (on `main`, or on an old/merged branch): carry the changes over to a fresh branch.
  **Never branch off another feature branch**; that would drag its commits into this PR.
  ```
  git -C <repo> fetch origin main
  git -C <repo> stash push -u -m "ship: <slug>"
  git -C <repo> checkout -b feature/<slug> origin/main
  git -C <repo> stash pop
  ```
  If `stash pop` conflicts, stop and tell the user (the stash is kept); don't resolve it silently.

## 3. Stage only this feature

Show `git -C <repo> status --short` and stage the feature's files by path. **Never stage** `.env*`,
`coverage/`, `.next/`, `dist/`, `src/generated/`, `.dev-logs/`, or unrelated edits. If a file's
connection to the feature is unclear, ask. A lockfile goes in only when a dependency was added or
changed in the same change.

## 4. Verify

If this session hasn't already run it on the final code, run `bash <repo>/scripts/verify-ci.sh`
(backend: add `--no-e2e` without local Postgres). Don't push red; report the failure instead.

## 5. Commit and push

Conventional message: `type(scope): summary` (feat, fix, test, ci, docs, chore), then a short body on
what and why. **No `Co-Authored-By`, no "Generated with" line.**
`git -C <repo> commit -F -` with a heredoc, then `git -C <repo> push -u origin <branch>`.

## 6. Draft PRs

`gh pr create --repo appzad-org/<repo> --draft --base main --head <branch> --title "<type(scope): summary>" --body "…"`.
Body: **What** (1–2 lines), **Details** (bullets), **Tests / verified** (what ran, real results). No
attribution line.

When both repos got a PR, link them: `gh pr edit <n> --repo appzad-org/<repo> --body "…"`, adding
"Pairs with <other PR URL>" to each.

## 7. Report

Branch, commit hash, and PR URL per repo, plus anything skipped. Then offer `/hms-announce` (and
`/hms-screenshot <route> <PR#>` for UI changes).
