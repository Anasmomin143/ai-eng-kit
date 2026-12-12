---
name: epic-resolve
description: Resolve an epic (a tracker issue with sub-issues) by running its open sub-issues — one at a time or a wave in parallel, each in its own worktree — with the feature or debug skill, then shipping each one after the user's yes. The current chat becomes the coordinator. It reads the epic, respects waves and "blocked by" links, asks how to run it and which model each part gets, starts and watches the workers, and reports. Use when the user gives an epic or tracker issue and says resolve, work, run or finish it or its sub-issues.
license: MIT
compatibility: Needs git and the GitHub CLI (gh) signed in. Parallel runs need an agent that can start child sessions or sub-agents; otherwise it runs the parts one after another in this session.
allowed-tools: Read, Grep, Glob, Bash(gh issue view *), Bash(gh api *), Bash(gh pr view *), Bash(gh pr list *), Bash(bash *epic-resolve/scripts/*)
---

# Epic resolve: coordinator → one worker per sub-issue

The epic is the issue the user named (a URL, `#158`, `repo#158`); a bare number is in `tickets.repo`.
With none named, use the epic this chat filed or discussed (a `created.txt` under `drafts.dir`, or a
link earlier in the chat); ask only if there are several.

**This chat is the coordinator** — new or with history. It never edits code. It reads the epic,
asks the user, starts one **worker** per sub-issue, watches them, and asks before each next step.
Workers do the work with the kit's own skills (`feature` or `debug`, then `ship`), so every part is
resolved exactly as if the user had run those skills by hand.

**Project playbook.** If the project has `docs/kit/epic-resolve.md` (or the folder the `playbooks`
Kit setting names), read it first.

**Use what this chat already knows:** decisions from the `epic` interview go into each worker's
brief; never re-ask a settled question. When resuming, reuse workers and worktrees that already
exist for a sub-issue; never start a second one for the same part.

## 0. Pick the run mode the environment allows

- **Child sessions** (the agent can start separate sessions linked to this one, and message them):
  best — each worker is a real session the user can open and steer.
- **Sub-agents** (the agent can run background sub-agents that edit files): good — one per part.
- **Neither:** run the parts **one at a time in this session**: build, ask, ship, then the next.

Say which mode you are using in one line.

## 1. Read the epic

```bash
gh issue view <E> --repo <repo> --json number,title,body,state,assignees,labels
gh api repos/<repo>/issues/<E>/sub_issues --paginate \
  --jq '.[] | {number, title, state, assignees: [.assignees[].login], labels: [.labels[].name]}'
gh api user --jq .login
```

Pick up the **open sub-issues assigned to the user** (all open ones when nobody is assigned); list
the rest without running them. Skip a sub-issue that already has an open or merged PR
(`gh pr list --repo <repo> --search "<n>" --state all`): report it instead.

**Waves:** from the tracker's wave table when it has one. Otherwise a part that edits the schema, the
permission catalog, or files another part creates goes in a later wave than that part.

**Blocked by:** for each part, read its open blockers:

```bash
gh api repos/<repo>/issues/<n>/dependencies/blocked_by --jq '[.[] | select(.state=="open") | "#\(.number)"] | join(" ")'
```

Empty means it can start. A blocker whose PR is already merged into the base branch no longer holds
anything back. Any other open blocker means the part is **waiting**: never start or offer it; re-read
the links before each new start. When the links and the wave table disagree, the links win. If every
part is waiting, report what each waits for and stop.

Show a table: number, title, wave, waiting for, difficulty, proposed model.

## 2. Ask how to run it

Ask (one decision per question, recommended first):
- **One at a time** (recommended unless wave 1 has 2+ parts and none touches the schema): one worker,
  shipped before the next starts; then **which first** (recommend the part with the migration and
  permissions).
- **All of the current wave in parallel**: each in its own worktree; one yes at the end ships them,
  one after another.

## 3. Confirm the models (when the agent lets you pick one per worker)

| Difficulty | When | Model |
|---|---|---|
| Small | copy, labels, styling, one layer, ~3 files, no API change | the agent's fastest model |
| Normal | a feature or a known-cause bug across layers, no schema change | the agent's balanced model |
| Hard | schema, money or numbering, permissions or tenancy, a new document format, an unknown-cause bug, the part with the decision record | the coordinator's own model |

Never above the coordinator's model. Ask "Start with these models?" with the table; on "change",
ask per part.

## 4. Start the workers

**Parallel:** first, one after another (they share `.git`), give each part its worktrees:

```bash
bash <skill-dir>/scripts/worktree.sh add <n> <slug>     # <worktrees.dir>/<n>/<repo> on <branch-prefix><slug>
```

`<skill-dir>` is this `SKILL.md`'s folder: [scripts/worktree.sh](scripts/worktree.sh). It cuts each
branch from a fresh base branch with no upstream (so a push can never land on the base) and copies
local `.env` files in.

Each worker's brief (fill in `<n>`, `<slug>`, `<E>`, the decisions table from the tracker):

```
Resolve <repo>#<n> "<title>", a sub-issue of epic #<E>. Work only on this issue.
WHERE: (one at a time) the normal checkouts. (parallel) only <worktrees.dir>/<n>/<repo> for each
repo, already on <branch-prefix><slug>; never run git in the main checkouts: other workers are busy.
1. Run the feature skill on #<n> (the debug skill when it is labelled as a bug). Parallel: skip its
   "start from current code" sync and point every path at your worktree.
2. Parallel: run every install, test and verify command through
   `KIT_ROOT=<project root> bash <skill-dir>/scripts/locked.sh <command>`: only one test run may go
   at a time on this machine.
3. Ask the user every open question yourself. Keep ONE status comment per issue, edited in place.
4. When it is built and verified, stop: don't commit or push. Start your final message with
   `READY #<n>` and one line on what changed, or `BLOCKED #<n>: <why>`.
5. Ship only when the coordinator forwards the user's go-ahead: run the ship skill. Parallel: stay
   on <branch-prefix><slug> (no new branch). Start the final message with `SHIPPED #<n> <PR URLs>`.
```

## 5. Watch

- **`READY #n`**, one at a time: ask "#n is built and verified. Ship it?". On yes, forward the
  user's words to the worker ("The user said yes: ship it.").
- **`READY #n`**, parallel: wait for the whole wave, then ask "Ship them all?" and ship **one worker
  at a time** (they share dev-server ports and the test lock).
- **`SHIPPED #n`**: check the PRs exist (`gh pr view <url> --json state,url`). One at a time: ask
  whether to start the next part. Parallel: the next wave starts only after this wave's PRs merged
  (no stacked PRs).
- **`BLOCKED`, or no marker** (the worker is waiting on the user): tell the user in one line with a
  link to the worker. Never answer for the user.

Never invent a worker's result: check the PR or the diff before calling a part done.

## 6. Finish

Report the epic link, then one line per part: model, status, PR links; plus what was skipped (closed,
someone else's, already had a PR, waiting) and what is still open. Offer: a team update (`announce`),
removing shipped worktrees (`worktree.sh remove <n>`; branches stay on the remote), and closing the
worker sessions.
