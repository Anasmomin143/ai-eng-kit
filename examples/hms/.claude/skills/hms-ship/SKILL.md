---
name: hms-ship
description: Ship finished HMS work — move it onto a fresh feature branch off origin/develop in each repo that changed, test UI changes in Claude in Chrome while recording GIFs, commit, push, publish the GIFs to the repo's pr-assets branch, and open linked PRs with the GIFs embedded in the description as proof. Use when the user says ship it, commit and open a PR, create a branch and PR, or "raise PRs" for backend/webapp changes.
argument-hint: <short feature name, e.g. "organization configuration">
allowed-tools: Read, Bash(git -C *), Bash(gh pr create *), Bash(gh pr edit *), Bash(gh pr view *), Bash(gh pr list *), Bash(gh pr checks *), Bash(bash backend/scripts/verify-ci.sh*), Bash(bash webapp/scripts/verify-ci.sh*), Bash(bash .claude/skills/hms-dev/dev.sh*), Bash(cp *), Bash(gh issue view *), Bash(gh issue comment *), Bash(bash .claude/skills/hms-ticket/status.sh*)
---

# HMS ship

Feature: **$ARGUMENTS**. Slug it for branch names (`feature/<kebab-case>`, e.g.
`feature/organization-configuration`).

Rules (from `AGENTS.md` rule 9): branch off a **fresh `origin/develop`** and PR into `develop` only (never `main`), PRs are **not drafts**, **no AI
attribution** in commits or PR bodies (and none in the GIFs), never merge, never force-push, never
`--no-verify`.

## 1. Find what changed

For `backend` and `webapp` (and any other repo the user names):
`git -C <repo> status --porcelain` and `git -C <repo> rev-parse --abbrev-ref HEAD`. Skip clean repos.

## 2. Get onto the right branch (per changed repo)

- **Already on a feature branch whose PR is open and the changes belong to it**
  (`gh pr list --head <branch> --state open`): stay; this becomes another commit on that PR.
- **Otherwise** (on `develop`, or on an old/merged branch): carry the changes over to a fresh branch.
  **Never branch off another feature branch**; that would drag its commits into this PR.
  ```
  git -C <repo> fetch origin develop
  git -C <repo> stash push -u -m "ship: <slug>"
  git -C <repo> checkout -b feature/<slug> origin/develop
  git -C <repo> stash pop
  ```
  If `stash pop` conflicts, stop and tell the user (the stash is kept); don't resolve it silently.

**Stacked PRs** (a PR whose base is another feature branch) lose their work when the base merges first:
backend#56 and webapp#38 merged into an already-merged branch and never reached `develop`. Once the base
PR merges, retarget before anything else merges: `gh pr edit <n> --repo appzad-org/<repo> --base develop`.

## 3. Stage only this feature

Show `git -C <repo> status --short` and stage the feature's files by path. **Never stage** `.env*`,
`coverage/`, `.next/`, `dist/`, `src/generated/`, `.dev-logs/`, or unrelated edits. If a file's
connection to the feature is unclear, ask. A lockfile goes in only when a dependency was added or
changed in the same change.

## 4. Verify

If this session hasn't already run it on the final code, run `bash <repo>/scripts/verify-ci.sh`
(backend: add `--no-e2e` without local Postgres). Don't push red; report the failure instead.

## 5. Test in Chrome and record GIFs (any change a user can see)

Do this **before committing**, so a bug found here is fixed in the same commit. Backend-only changes
skip it: list the API checks (e2e cases) under *Tests / verified* instead.

1. App up: `bash .claude/skills/hms-dev/dev.sh up` (report its ok/FAIL lines).
2. **Claude in Chrome** (the user's Chrome, already signed in): one ToolSearch for `tabs_context_mcp,
   tabs_create_mcp, navigate, computer, find, browser_batch, gif_creator, read_network_requests,
   tabs_close_mcp`. `tabs_context_mcp {createIfEmpty}`, then work in that new tab.
   Open `http://localhost:5173/home?to=<route>`. **Clerk sign-in page → stop and ask the user to sign
   in**; never type credentials.
3. Script the walkthrough from the issue's *Done when* list: the happy path plus the main error path.
   **Check the demo data first** (read-only SQL or the UI): seed data can have duplicate doctor names
   or bookings in slots the doctor doesn't offer, which makes a demo prove the wrong thing.
4. Record **one flow per GIF**: `gif_creator start_recording` → screenshot → actions → screenshot →
   `stop_recording` → **`export {download: true, filename: "<feature>-<flow>.gif",
   options: {showWatermark: false}}`** right away. `start_recording` wipes unexported frames, and a
   GIF holds at most 50 frames. Keep each GIF under ~3 MB (fewer frames, or a higher `quality`
   number): they live in the repo's `pr-assets` branch, which every full clone downloads.
5. Click from **full-resolution** screenshots (or `find` refs); coordinates read off a scaled
   screenshot miss small menu items. A click that "did nothing" is usually a miss: check
   `read_network_requests` before calling it a bug.
6. Wrong behaviour → stop, fix, re-run `verify-ci.sh`, re-record. Put back any record you changed only
   for the demo, and note any record you created (it stays in the local DB).
7. Close the tabs you opened (`tabs_close_mcp`). The GIFs stay in `~/Downloads` for step 7.

## 6. Commit and push

Conventional message: `type(scope): summary` (feat, fix, test, ci, docs, chore), then a short body on
what and why. **No `Co-Authored-By`, no "Generated with" line.**
`git -C <repo> commit -F -` with a heredoc, then `git -C <repo> push -u origin <branch>`.

## 7. PRs, with the GIFs in the description

**Never upload GIFs through Chrome or GitHub's web editor** (slow, token-heavy). Publish them with git,
then create the PR with them already in the body.

1. **Publish the GIFs** to the UI repo's `pr-assets` branch: an orphan branch that only holds demo
   media and never merges into `main`. Use a throwaway worktree so the feature checkout is untouched
   (`A` = a folder in the scratchpad; `<branch>` = the feature branch, e.g.
   `feature/appointment-status`):
   ```
   git -C <repo> fetch origin pr-assets      # fails the first time: the branch doesn't exist yet
   git -C <repo> worktree add --detach "$A" origin/pr-assets   # or, first time: git -C <repo> worktree add --orphan -b pr-assets "$A"
   mkdir -p "$A/<branch>" && cp ~/Downloads/<feature>-*.gif "$A/<branch>/"
   git -C "$A" add -A && git -C "$A" commit -m "chore(pr-assets): demo GIFs for <branch>"
   git -C "$A" push origin HEAD:pr-assets
   git -C <repo> worktree remove "$A"
   ```
   Only fast-forward pushes; never force-push `pr-assets` (other PRs' GIFs live there).
2. **Create the PR with the GIFs in it**: `gh pr create --repo appzad-org/<repo> --base develop
   --head <branch> --title "<type(scope): summary>" --body-file <file>`. Body: **What** (1–2 lines),
   **Details** (bullets), **Tests / verified** (what ran, real results, including the Chrome
   walkthrough), **Done when** when working from an issue (the same checkbox list as the step 8
   comment), and for the UI PR a **Demo** section, one bold caption per GIF followed by
   `![<caption>](https://github.com/appzad-org/<repo>/blob/pr-assets/<branch>/<file>.gif?raw=true)`
   (the `blob/…?raw=true` form renders for anyone with access to the private repo). No attribution
   line. **Working from an issue:** link it in the body: `Closes appzad-org/backend#<n>` in the PR
   that completes it (the UI PR when both repos change), `Part of appzad-org/backend#<n>` in the
   other one.
3. Check the links resolve without a browser, then remove the local copies. Once a GIF is on
   `pr-assets` with the same size, `~/Downloads` doesn't need it:
   ```
   find ~/Downloads -maxdepth 1 -name '<feature>-*.gif' | while read -r f; do
     size="$(gh api "repos/appzad-org/<repo>/contents/<branch>/$(basename "$f")?ref=pr-assets" --jq .size)"
     [ "$size" = "$(wc -c < "$f" | tr -d ' ')" ] && rm -- "${f:?}" || echo "kept: $f"
   done
   ```
   A GIF that fails the check stays in `~/Downloads`: its link is broken, so fix that first.
4. Backend or other non-UI PRs: no GIFs; create them the same way without the **Demo** section.

When both repos got a PR, link them with `gh pr edit --body-file`: "Pairs with <other PR URL>" in each,
and "Demo GIFs: <UI PR URL>" in the backend PR. Edit from the body file you wrote (or
`gh pr view --json body`) so the GIF links stay.

## 8. Issue status, checkboxes and root cause

- **Checkboxes** (working from an issue): every ship posts a comment with the checkboxes from the
  issue's description (*Done when* / *Acceptance criteria*, and any other checklist in it), copied
  word for word. Tick (`- [x]`) each one that is **met and verified**, by this work (verify-ci, e2e
  cases, the Chrome walkthrough) or by work already merged. Leave the rest `- [ ]` with a short why
  (production-only, a person's action such as rotating a key, a follow-up). Head it
  `**Done when — status after <PR URLs>**`. Don't edit the issue description. Write the comment to a
  scratch file, then run `gh issue comment <n> --repo appzad-org/<repo> --body-file <file>`.
- **Status:** `bash .claude/skills/hms-ticket/status.sh "In review" <issue ref>`. No issue: pass the
  PR URL(s) instead, so the PRs themselves are on the board. A `needs: gh auth refresh -s project`
  line doesn't fail the ship; report it.
- **Bug fix** (the issue is labeled `bug`, or the work came through `hms-debug`): post the root cause
  and fix on the issue, 1–2 lines each, no more:
  ```
  Root cause: <1–2 lines, with file:line>
  Fix: <1–2 lines> (<PR URLs>)
  ```
  Write it to a scratch file, then `gh issue comment <n> --repo appzad-org/<repo> --body-file <file>`.
  No issue: put the same two lines at the top of the PR body's **Details** instead.

## 9. Report

Branch, commit hash, PR URL and CI (`gh pr checks`, read once) per repo; which GIFs were embedded
where, and any kept in `~/Downloads`; the issue's new status, the checkbox comment link (what's ticked, what's still open), and the root-cause comment link (bug fixes); demo data you created or
changed; anything skipped. Then offer `/hms-announce` (team update, sets *Ready to test*).
