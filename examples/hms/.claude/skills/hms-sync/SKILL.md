---
name: hms-sync
description: Sync all HMS repos and the AI engineering kit in one call — every repo (backend, webapp, roadmap, ai-engineering-kit) to its default branch and pulled, the kit's examples/hms copy of the HMS root synced in whichever direction changed, and merged PRs that never reached develop flagged. Use when the user says sync, pull, or update everything / all repos / all branches / the kit.
allowed-tools: Read, Bash(bash .claude/skills/hms-sync/sync.sh*), Bash(git -C * stash *), Bash(git -C * checkout *), Bash(git -C * pull --ff-only*), Bash(git -C * status*), Bash(git -C * diff *)
---

# HMS sync

One script call, then act on what it prints. Never force, discard, or resolve anything on your own.

## 1. Run it

```
bash .claude/skills/hms-sync/sync.sh
```

It prints three sections:

1. **repos** (from `hms-status/sync-repos.sh`): per repo `ok` (switched to the default branch and
   pulled), `DIRTY` (uncommitted work; nothing touched), or `FAILED` (e.g. a pull that can't
   fast-forward), plus the last 5 commits. The kit is one of these repos, so it gets pulled here too.
2. **kit example**: the kit's `examples/hms` is the only versioned copy of the HMS root (`AGENTS.md`
   and its shims, `.graphifyignore`, `docs/`, `.claude/skills/`):
   - `in sync`: nothing to do.
   - `ROOT -> KIT`: the root changed, so it was copied into the kit and left **uncommitted**.
   - `KIT -> ROOT`: the pull brought a teammate's `examples/hms` changes, so they were copied into the
     live root (files listed).
   - `KIT DIRTY`: the kit has uncommitted work, so nothing was pulled or copied. "Match the HMS root"
     means it's a sync that was never committed.
   - `CONFLICT`: the pull changed `examples/hms` *and* the root has local edits. Nothing was copied;
     both file lists are printed.
3. **stranded merges**: `STRANDED <repo>#<n>` is a PR merged into a branch other than the default
   one whose work isn't on it (a stacked PR whose base merged first). `none` when clean.

## 2. Act on it

- **`DIRTY` repo:** ask the user what to do (stash, commit, stay on the branch, or skip). After a
  stash or commit, run `git -C <repo> checkout <default> && git -C <repo> pull --ff-only` for that
  repo. Report `FAILED` rows as they are.
- **`ROOT -> KIT`, or `KIT DIRTY` matching the root:** offer to commit it in the kit on a fresh branch
  off `origin/develop` (e.g. `docs/sync-hms-example`), then open a **draft** PR with no AI attribution.
  Do it only on a yes.
- **`KIT -> ROOT`:** say which skills or docs changed. Changed skills load in a new session.
- **`CONFLICT`:** show both lists. Per file, ask which side wins, or have the user merge it by hand.
  Then re-run the script. Never copy either way over the other on your own.
- **`STRANDED`:** the work isn't on `develop`. Offer to recover it: a fresh branch off `origin/develop`,
  cherry-pick the PR's commits, and a new draft PR. Do it only on a yes.

## 3. Report, briefly

One line per repo (what the sync did, anything dirty or failed), the kit example result, and any
stranded PRs. For the built-vs-planned picture, offer `/hms-status`.
