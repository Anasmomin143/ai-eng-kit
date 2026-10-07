---
name: ship
description: Ship finished work — move it onto a fresh feature branch off the up-to-date default branch in each repo that changed, stage only the feature's files, verify, commit, push, open linked draft PRs, and comment on the issue it came from with its checkboxes ticked where the work meets them. Use when the user says ship it, commit and open a PR, or create a branch and PR.
license: MIT
compatibility: Requires a shell with git, and the GitHub CLI (gh) signed in to open the PRs. Without gh it stops after the push and reports the branch (and leaves the issue's checkboxes to the user).
allowed-tools: Read, Bash(git -C *), Bash(gh pr create *), Bash(gh pr edit *), Bash(gh pr view *), Bash(gh pr list *), Bash(bash *scripts/verify-ci.sh*), Bash(gh issue view *), Bash(gh issue comment *)
---

# Ship

The feature is the one the user named when invoking this skill (or the work just finished in this
session). Branch name: `feature/<kebab-case slug>` unless the project's entry file sets a different
convention. "Entry file" means the project's `AGENTS.md` (or `CLAUDE.md` / `GEMINI.md` when that is
where its instructions live).

**Read the project's git rules in the entry file first.** They override the defaults below, especially
**commit/PR attribution** (some projects forbid AI attribution lines — if so, also leave out any
attribution your own tooling would add by default) and whether PRs start as drafts.
Always: never merge, never force-push, never `--no-verify`.

## 1. Find what changed

For each repo in the project (the entry file's repo map, or the root repo):
`git -C <repo> status --porcelain`, `git -C <repo> rev-parse --abbrev-ref HEAD`. Skip clean repos.
Default branch: `git -C <repo> symbolic-ref --short refs/remotes/origin/HEAD` (strip `origin/`).

## 2. Get onto the right branch (per changed repo)

- **On a feature branch with an open PR that these changes belong to** → stay; add a commit to it.
- **Otherwise** (on the default branch, or an old/merged branch) → carry the changes to a fresh branch
  cut from the **remote** default branch. Never branch off another feature branch; its commits would
  leak into this PR.
  ```
  git -C <repo> fetch origin <default>
  git -C <repo> stash push -u -m "ship: <slug>"
  git -C <repo> checkout -b feature/<slug> origin/<default>
  git -C <repo> stash pop
  ```
  If `stash pop` conflicts, stop and tell the user (the stash is kept).

## 3. Stage only this feature

Show `git status --short`, then stage the feature's files by path. Never stage env files, build/coverage
output, generated code, or unrelated edits. Include a lockfile only when a dependency changed. Ask if a
file's connection is unclear.

## 4. Verify, commit, push

Run the project's CI-mirroring script if it has one (else its lint/typecheck/tests) unless this session
already verified the final code. Don't push red. Commit with a conventional message
(`type(scope): summary` + a short why), following the attribution rule from the entry file. Then
`git -C <repo> push -u origin <branch>`.

## 5. Draft PRs

`gh pr create --repo <owner/repo> --draft --base <default> --head <branch> --title … --body …`. Body:
What, Details, Tests / verified (real results), and **Done when** when the work came from an issue
(the same checkbox list as the step 6 comment). When several repos got
PRs for one feature, add "Pairs with <url>" to each via `gh pr edit`.

If `gh` isn't available, stop after the push and give the user the branch name and the repo's compare
URL so they can open the PR themselves.

## 6. Comment the issue's checkboxes

When the work came from an issue (the user named one, or the feature was picked from one), every ship
posts a comment with the checkboxes from its description (*Done when*, *Acceptance criteria*, and any
other checklist in it), copied word for word. Tick (`- [x]`) each one that is **met and verified**, by
this work (the verify run, tests, a walkthrough) or by work already merged. Leave the rest `- [ ]` with
a short why (production-only, a person's action, a follow-up). Head it
`**Done when — status after <PR URLs>**`. Don't edit the issue description. Read the issue with
`gh issue view`, write the comment to a file, then run `gh issue comment <n> --repo <owner/repo>
--body-file <file>`. Without `gh`, put the same list in the report for the user to post.

## 7. Report

Branch, commit, PR URL per repo, the checkbox comment link, and anything skipped.
Offer the `announce` skill.
