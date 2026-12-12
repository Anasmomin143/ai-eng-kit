---
name: sync
description: Sync every project repo in one call — each clean repo switched to its base branch and fast-forwarded, dirty repos left alone and reported, and merged PRs whose work never reached the base branch (stacked PRs whose base merged first) flagged with a recovery offer. Never forces, discards or resolves anything on its own. Use when the user says sync, pull, or update everything / all repos / all branches, or before starting new work.
license: MIT
compatibility: Needs bash and git; the GitHub CLI (gh), signed in, adds the stranded-merge check.
allowed-tools: Read, Bash(bash *sync/scripts/sync.sh*), Bash(git -C * stash *), Bash(git -C * checkout *), Bash(git -C * pull --ff-only*), Bash(git -C * status*), Bash(git -C * diff *)
---

# Sync

One script call, then act on what it prints. Never force, discard, or resolve anything on your own.

**Project playbook.** If the project has `docs/kit/sync.md` (or the folder the `playbooks` Kit
setting names), read it first: extra things to sync (a mirrored folder, generated files) and what to
do after.

## 1. Run it

```bash
bash <skill-dir>/scripts/sync.sh [project root]
```

`<skill-dir>` is this `SKILL.md`'s folder: [scripts/sync.sh](scripts/sync.sh). Repos come from the
`repos` Kit setting (else the root if it is a repo, else every direct subfolder that is one); each
syncs to `base-branch.<repo>`, then `base-branch`, then the remote's default branch. It prints:

1. **repos**: per repo `ok` (switched to its base branch and pulled), `DIRTY` (uncommitted work;
   nothing touched), or `FAILED` (a pull that can't fast-forward), plus recent commits.
2. **stranded merges**: `STRANDED <repo>#<n>` is a PR merged into a branch other than the base
   branch whose work isn't on it. `none` when clean.

## 2. Act on it

- **`DIRTY` repo:** ask what to do (stash, commit, stay on the branch, or skip). After a stash or a
  commit, run `git -C <repo> checkout <base> && git -C <repo> pull --ff-only` for that repo.
- **`FAILED`:** report it as is, with the reason; never reset or force.
- **`STRANDED`:** offer to recover it — a fresh branch off the base branch, cherry-pick the PR's
  commits, and a new PR through the `ship` skill. Only on a yes.
- If the pull changed the project's entry file or its own skills, say so: re-read `AGENTS.md` now;
  changed skills load in a new session.

## 3. Report, briefly

One line per repo, then any stranded PRs. For the built-vs-planned picture, offer the `status` skill.
