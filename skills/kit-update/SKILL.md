---
name: kit-update
description: Update the AI engineering kit to the latest version from its remote and refresh the skills installed from it. Use when the user asks to update, upgrade, sync, or pull the engineering kit or its skills, wants a teammate's latest skill changes, or asks which kit version they are on.
license: MIT
compatibility: Requires a shell with git and bash, and a git checkout of the kit on this machine. Installs managed by a tool's own plugin or extension system are updated with that tool's update command instead.
allowed-tools: Read, Bash(bash *kit-update/scripts/update-kit.sh*), Bash(git -C * status*), Bash(git -C * log *), Bash(git -C * branch backup/*)
---

# Kit update

**Project playbook.** If the project has `docs/kit/kit-update.md` (or the folder the `playbooks` Kit
setting names), read it first: it is this skill tailored to the project by the `setup` skill, and
its steps, paths, commands and rules win over this file's defaults where they differ.

Get this machine onto the latest version of the kit. Keep it cheap: one script call, then report.

**When this is needed.** Skills linked from a local checkout are read live by every agent on the
machine, so a change made here in one agent is already there in the others — nothing to sync. An update
is only needed to receive changes that someone pushed from **another** machine.

## 1. Run the update (one call)

```
bash <skill-dir>/scripts/update-kit.sh [<kit-checkout>]
```

`<skill-dir>` is the directory this `SKILL.md` was loaded from — the script is
[scripts/update-kit.sh](scripts/update-kit.sh) next to it. Run it from the project root. It finds the
kit checkout on its own (the checkout this skill is linked from, or an `ai-engineering-kit/` folder in
the current directory); pass the path only if it reports `NO CHECKOUT` and the user tells you where
the kit is.

It fetches, then acts on the `RESULT` it prints:

| `RESULT` | What happened | What you do |
|---|---|---|
| `updated` | Fast-forwarded the default branch; lists the commits pulled and the skills changed | Report them |
| `up to date` | Nothing new upstream | Say so |
| `DIRTY` | Uncommitted work in the kit; **nothing was pulled** | Ask the user: commit, stash, or leave it. Never stash or discard on your own |
| `ON BRANCH` | The kit is on a feature branch; **nothing was pulled or switched** | Tell the user how far behind the default branch it is; switch only if they ask |
| `DIVERGED` | The local branch and the remote no longer share history; **nothing was pulled** | If the detail says every local change is already upstream (the remote's history was rewritten), ask the user, then keep a backup and move: `git -C <kit> branch backup/pre-update && git -C <kit> reset --hard origin/<default>`. If local commits are listed, show them and ask what to do; never reset them away unasked |
| `FAILED` | Fetch or fast-forward failed | Report the detail line as is; don't force anything |
| `NO CHECKOUT` | This skill runs from an installed copy and no checkout was found | Go to step 2 |

Where this checkout is already linked into a skills directory, the script also links skills that are
new upstream and removes links to skills that were deleted. It never replaces a real folder.

## 2. Refresh installs that are copies

A linked install needs nothing more. A **copy** does not follow the checkout:

- **Installed by a tool's plugin or extension system** — use that tool's own update, e.g. in Claude Code
  `/plugin marketplace update ai-eng-kit`, in Gemini CLI `gemini extensions update ai-eng`. Give the
  user the command for the tool they are in; don't guess at others.
- **Copied skill folders** (real folders, not links, in the project's `.agents/skills` or
  `.claude/skills`, or in `~/.agents/skills`) — re-copy them from the updated checkout:
  `bash <kit-checkout>/scripts/install-skills.sh --dest <that skills dir> --force`.
  `--force` overwrites local edits to those copies, so **ask first**.

## 3. Report, briefly

- **Kit:** the path, the result, and the version (`old -> new` when it changed).
- **Changed:** the skills added, modified, or removed.
- **Still to do:** any copy that needs the user's own update command, and that the agent needs a new
  session (or a skills reload) to pick up changed skills.
