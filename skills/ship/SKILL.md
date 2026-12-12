---
name: ship
description: Ship finished work — move it onto a fresh branch off the up-to-date base branch in each repo that changed, stage only the feature's files, verify (and walk through user-visible changes in a browser when the project asks for it), commit, push, open linked PRs, and comment on the issue it came from with its checkboxes ticked where the work meets them. Use when the user says ship it, commit and open a PR, raise PRs, or create a branch and PR.
license: MIT
compatibility: Requires a shell with git, and the GitHub CLI (gh) signed in to open the PRs. Without gh it stops after the push and reports the branch (and leaves the issue's checkboxes to the user).
allowed-tools: Read, Write, Bash(git -C *), Bash(gh pr create *), Bash(gh pr edit *), Bash(gh pr view *), Bash(gh pr list *), Bash(gh pr checks *), Bash(bash *scripts/verify-ci.sh*), Bash(npm run *), Bash(npx *), Bash(pnpm *), Bash(yarn *), Bash(make *), Bash(gh issue view *), Bash(gh issue comment *), Bash(gh api *), Bash(bash *ship/scripts/board.sh*)
---

# Ship

**Project playbook.** If the project has `docs/kit/ship.md` (or the folder the `playbooks` Kit
setting names), read it first: it is this skill tailored to the project by the `setup` skill, and
its steps, paths, commands and rules win over this file's defaults where they differ.

The feature is the one the user named when invoking this skill (or the work just finished in this
session).

## 0. Read the project's rules and settings

From the entry file (`AGENTS.md`, or `CLAUDE.md` / `GEMINI.md`): its git rules, and the `Kit
settings` block. Defaults apply to any key that is missing:

| Key | Default | Used for |
|---|---|---|
| `repos` | auto-discover | which repos to check |
| `base-branch` / `base-branch.<repo>` | the remote's default branch | where the branch starts, what the PR targets |
| `branch-prefix` | `feature/` (bug fixes `fix/`) | branch name `<prefix><kebab-case slug>` |
| `pr-draft` | `true` | `--draft` or not |
| `pr-reviewers` | none | `--reviewer` |
| `commit-style` | `conventional` | `type(scope): summary` + a short why |
| `attribution` | `none` | `none`: **no** `Co-Authored-By`, "Generated with" or similar lines in commits or PR bodies, even if your own tooling adds them by default |
| `verify.<repo>` | the repo's lint + typecheck + tests | step 4 |
| `ui-check`, `app-url` | `none` | step 5 |
| `tickets.repo` | `per-repo` | where `Closes #n` points |

The entry file's own prose overrides the defaults when it says something different. Always: never
merge, never force-push, never `--no-verify`.

## 1. Find what changed

For each repo: `git -C <repo> status --porcelain`, `git -C <repo> rev-parse --abbrev-ref HEAD`. Skip
clean repos.

## 2. Get onto the right branch (per changed repo)

- **On a branch whose open PR these changes belong to** (`gh pr list --head <branch> --state open`)
  → stay; add a commit to it.
- **Otherwise** (on the base branch, or an old/merged branch) → carry the changes to a fresh branch
  cut from the **remote** base branch. Never branch off another feature branch; its commits would
  leak into this PR.
  ```
  git -C <repo> fetch origin <base>
  git -C <repo> stash push -u -m "ship: <slug>"
  git -C <repo> checkout -b <prefix><slug> origin/<base>
  git -C <repo> stash pop
  ```
  If `stash pop` conflicts, stop and tell the user (the stash is kept). Don't resolve it silently.

A PR stacked on another feature branch loses its work if that base merges first: once the base PR
merges, retarget with `gh pr edit <n> --base <base>` before anything else merges.

## 3. Stage only this feature

Show `git status --short`, then stage the feature's files by path. Never stage env files, build or
coverage output, generated code, dev logs, or unrelated edits. Include a lockfile only when a
dependency changed. Ask if a file's connection is unclear.

## 4. Verify

Run `verify.<repo>` from inside the repo (else the repo's check-only lint, typecheck and relevant
tests) unless this session already verified the final code. Never an auto-fixing lint. Don't push red:
report the failure instead.

## 5. Walk through it in a browser (only when `ui-check: browser` and a user can see the change)

Do this **before committing**, so a bug found here is fixed in the same commit. Server-only changes
skip it and list their API checks under *Tests / verified* instead.

1. App up: the `dev` skill (`up`). Report its ok/FAIL lines.
2. Use the browser-automation tool this environment offers, ideally the user's own signed-in browser.
   Open `app-url` plus the route. **A sign-in page → stop and ask the user to sign in**; never type
   credentials.
3. Script the walkthrough from the issue's acceptance criteria: the happy path plus the main error
   path. Check the demo data first: odd seed data can make a walkthrough prove the wrong thing.
4. Click from full-resolution screenshots or element references. A click that "did nothing" is usually
   a miss: check the network log before calling it a bug.
5. Wrong behavior → stop, fix, re-verify, re-test. Put back any record you changed only for the test,
   and note any you created. Close the tabs you opened. Don't record or publish demo media unless the
   user asks.

No browser tool available → say so and list what the user should click through.

## 6. Commit and push

Per `commit-style`, with a short body on what and why, following `attribution`. Then
`git -C <repo> push -u origin <branch>`.

## 7. PRs

`gh pr create --repo <owner/repo> --base <base> --head <branch> --title … --body-file <file>`, plus
`--draft` when `pr-draft` is true and `--reviewer` for `pr-reviewers`. Body: **What** (1–2 lines),
**Details** (bullets), **Tests / verified** (real results, including the walkthrough), and **Done
when** when the work came from an issue (the same checkbox list as the step 8 comment).

Working from an issue: `Closes <tickets-repo>#<n>` in the PR that completes it (the UI PR when
several repos change), `Part of <tickets-repo>#<n>` in the others. When several repos got PRs for
one feature, add "Pairs with <url>" to each with `gh pr edit --body-file`.

Without `gh`, stop after the push and give the user the branch name and the compare URL.

## 8. Issue status comment and board

**One status comment per issue, ever.** Checkboxes, root cause, retest notes, later rounds and
corrections all go into a single comment; never post a second one. Find yours first:

```
gh api repos/<owner/repo>/issues/<n>/comments --paginate \
  --jq '.[] | select(.user.login=="'"$(gh api user --jq .login)"'") | select(.body | startswith("**Done when")) | .id'
```

If it exists, rewrite it in place: `gh api -X PATCH repos/<owner/repo>/issues/comments/<id> -F
body=@<file>`. If not, post it once: `gh issue comment <n> --repo <owner/repo> --body-file <file>`.
Write the full body to a scratch file either way.

- **Checkboxes** (working from an issue): every checkbox from the issue's description (*Done when*,
  *Acceptance criteria*, any other checklist), copied word for word, all in this one comment. Tick
  (`- [x]`) each one that is **met and verified**, by this work (the verify run, tests, the
  walkthrough) or by work already merged. Leave the rest `- [ ]` with a short why (production-only, a
  person's action, a follow-up). Head it `**Done when — status after <PR URLs>**` (on a later round,
  list every round's PRs). Don't edit the issue description.
- **Bug fix** (labeled as a bug, or the work came through the `debug` skill): add two lines under the
  checkboxes, no more: `Root cause: <1–2 lines, with file:line>` and `Fix: <1–2 lines> (<PR URLs>)`.
  No issue → put them at the top of the PR's **Details** instead.
- **Other issues you report on** (a retest on a tracker, a note on a sibling ticket): the same rule —
  one comment per issue, edited on later updates.
- **Board** (when `tickets.board` and `tickets.status.review` are set): move the issue — or, with no
  issue, the PRs — to review: `bash <skill-dir>/scripts/board.sh <tickets.board>
  "<tickets.status.review>" <issue or PR URLs>` ([scripts/board.sh](scripts/board.sh)). A
  `needs: gh auth refresh -s project` line doesn't fail the ship; report it.

Without `gh`, put the same text in the report.

## 9. Report

Per repo: branch, commit, PR URL, and CI (`gh pr checks`, read once); what the walkthrough covered;
the issue's board status, the comment link and what's still unticked; demo data you created or changed; anything skipped. Offer
the `announce` skill.
