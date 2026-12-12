---
name: setup
description: Set up the AI engineering kit for any project — a brand-new empty folder, an early codebase, or a large one mid-flight — or re-tune an existing setup. Scans and analyses the code (repos, stack, commands, CI, branches, work in flight, existing agent files and docs), grills the user relentlessly on everything it cannot detect, then writes the project's AGENTS.md, its Kit settings, a compact docs/ knowledge base, and a playbook per skill that tailors every kit skill to this project. For an empty folder it offers stack and framework options and scaffolds the starting code base first. Use when the user says set up the kit, onboard this project, configure the engineering kit, start a new project with the kit, or re-run setup.
license: MIT
compatibility: Needs file read/write access to the project. A shell with bash and git makes the scan automatic; the GitHub CLI (gh), when signed in, adds PR, issue and board history. Without a shell, inspect the same things by reading files.
allowed-tools: Read, Grep, Glob, Edit, Write, Bash(bash *setup/scripts/scan-project.sh*), Bash(git -C * log *), Bash(git -C * branch *), Bash(git -C * remote *), Bash(git init*), Bash(git mv *), Bash(ln -s *), Bash(mkdir *)
---

# Setup

Turn the kit's generic skills into this project's workflow. The project's specifics end up in three
places the skills already read:

- the **entry file** (`AGENTS.md`, with `CLAUDE.md` / `GEMINI.md` shims): rules, plus the
  `Kit settings` block;
- **`docs/`**: the knowledge base (architecture, domain, conventions, features, decisions, progress);
- **`docs/kit/<skill>.md` playbooks**: each kit skill tailored to this project (see
  [references/playbooks.md](references/playbooks.md)). Skills read their playbook first, so the kit
  stays generic and keeps updating while every skill behaves as if it were written for this repo.

Work in this order and don't skip the talking:
**explain → scan → analyse → grill → confirm → (scaffold) → write → check → guide.**
Everything is written from the actual code plus the user's answers. Never invent a convention, a
command, or a rule the user didn't confirm. Keep a task list the user can follow.

## 0. Explain, and invite questions

Before touching anything, tell the user in a few lines what setup does and leaves behind, then ask
if they have questions:

> I'll scan this project (read-only) and read a few representative files per area. Then I'll grill
> you, round by round, on everything I can't detect: product, workflow, commands, rules, tickets.
> I'll show you the exact files I plan to write; nothing is written until you say yes. You end up
> with AGENTS.md, Kit settings, a compact docs/ and a playbook per skill, plus a guide to using the
> kit here. Any questions before I start?

## 1. Find the root and the mode

The **root** is the folder the user opens in their agent: one repo, or a folder holding several
sibling repos. Confirm it when it's unclear (you're inside one repo of a multi-repo product).

Pick the mode from the scan (step 2) and say which:

- **New** — no source files yet (an empty folder, or only notes and a README). Go through
  [references/scaffold.md](references/scaffold.md): grill the product, offer stacks, scaffold and
  prove the starting code base, then come back to step 6 to write the kit files.
- **Adopt** — code exists but no `Kit settings` block. Covers every stage: an early prototype, a
  live product mid-flight with open PRs and branches, or a codebase with its own agent files (keep
  the user's content; restructure only with their OK; never drop a rule they wrote). Mid-flight work
  is respected: setup never switches branches, touches uncommitted work, or rewrites history.
- **Re-tune** — a `Kit settings` block exists. Ask what they want: review and change settings, detect
  again (new repos, changed commands), refresh or add playbooks, fill missing docs, or a full redo.
  Do only that (the bank's "Re-tune mode" section).

## 2. Scan (one call, read-only)

```
bash <skill-dir>/scripts/scan-project.sh <project-root>
```

`<skill-dir>` is the folder this `SKILL.md` was loaded from: the script is
[scripts/scan-project.sh](scripts/scan-project.sh). It prints repos, remotes, long-lived branches,
where merged PRs went, draft habits, commit style, AI-attribution lines, manifests, package managers,
scripts, frameworks, test/lint tools, migrations, env key **names**, ports, CI steps, the project's
stage and work in flight (commits, branches ahead, open PRs and issues, boards), existing agent
files, docs, skills and playbooks, and the installed CLIs. Without a shell, gather the same by
reading files.

Show the user a **short summary of what you detected** (8–15 lines: repos and branches, stack per
repo, commands, CI, stage and in-flight work, existing docs and agent files) and ask them to correct
anything wrong. A wrong detected fact is worth more to fix now than any question.

## 3. Analyse (read-only)

Read what the scan points at — the entry file(s), each repo's README, one CI workflow, each app's
manifest — then, **per area** (each app, then API, data, UI, auth, jobs, tests), two or three
representative files: a typical handler, a typical screen, the schema, a test. When the agent can run
sub-agents, send one per area with a narrow brief and merge their reports. Note for each area: the
conventions with a `file:line` example, the commands, and what a newcomer would get wrong. These
notes become `docs/` and the playbooks; uncertain ones become grill questions.

## 4. Grill (relentless)

Run the `grill` skill's interview, seeded from [references/questions.md](references/questions.md)
in its order. Rules:

- **Ask only what the scan and analysis didn't settle.** When they found an answer, offer it as the
  recommended option ("`develop` — 27 of the last 30 merged PRs went there").
- **Keep going until the frontier is empty**: every round of the bank that applies, plus every
  follow-up the answers open, plus every convention from step 3 you are not sure of. Expect 8–15
  rounds for a real product, 3–5 for a small single repo. Never stop just because the bank ran out
  while a decision is still open.
- Questions use this project's real repos, branches, scripts, folders and screens.
- If an answer contradicts the code, say so and ask which is true.
- End with a recap (decision → answer) the user confirms.

## 5. Confirm the plan

Show the plan before writing:

- the files you'll **add**, the files you'll **change** (with what changes), and the files you'll
  **leave alone**;
- the full `Kit settings` block;
- which `docs/` files and which `docs/kit/` playbooks you'll create, and which you'll skip (only what
  this project needs);
- which companion skills stay on (the `companions` setting) and any housekeeping (step 6.6).

Write only after the user says yes. If they want changes, revise and show the plan again.

## 6. Write

All writes are non-destructive: never overwrite a file the user wrote without showing the change.

1. **Entry file.** Start from [assets/AGENTS.md.template](assets/AGENTS.md.template). Fill every
   section from the analysis and the answers; delete sections that don't apply; leave **no**
   `<PLACEHOLDER>`. Keep it under ~200 lines, with detail going to `docs/`. In **adopt** mode with an
   existing `CLAUDE.md`, move it to `AGENTS.md` with `git mv` (ask first), keep the user's text, and
   fit it into the template's sections.
2. **Kit settings.** Under `## Kit settings`, write only keys that differ from the defaults, plus
   `settings-version: 1`. Schema and defaults: [references/settings.md](references/settings.md). The
   fence's info string must be exactly `yaml kit-settings`.
3. **Shims.** Add `CLAUDE.md` and `GEMINI.md` from [assets/](assets/) where absent (one line each,
   importing `AGENTS.md`). If one exists and isn't a shim, leave it alone and say so.
4. **docs/.** For each agreed file, use the matching `assets/docs/*/README.md` as the brief and write
   a **short** doc from the code you read: pointers to real files, non-obvious rules, gotchas. Never
   paste code. `docs/progress/state.md` comes from the git log, open PRs and issues, and the user's
   answers (in adopt mode it records what is in flight). `docs/development/workflow.md` gets the
   guide from step 8. For a large codebase, ask whether to fill all docs now or area by area.
5. **Playbooks.** For each skill this project will use, write `docs/kit/<skill>.md` from the
   analysis, as [references/playbooks.md](references/playbooks.md) describes: what that skill
   cannot know on its own, with real paths and commands. Skip skills the project won't use.
6. **Housekeeping**, each only with the user's OK: add `.dev-logs/`, `graphify-out/`, the drafts
   folder (`drafts.dir`, default `.kit/drafts`) and the worktrees folder to `.gitignore`. If the
   project has its own skills in `.claude/skills` or `.agents/skills`, link each into the other
   (`ln -s ../../.claude/skills/<name> .agents/skills/<name>`) so every agent sees them; offer to fold
   overlapping project skills into playbooks (playbooks.md, last section).
7. **Check your work.** Re-read the entry file: no placeholders, every command you wrote exists (a
   package script, a Makefile target, a file), every path exists, the settings block parses (one
   `key: value` per line, keys from the schema), and every playbook's paths exist.

## 7. (New projects) commit nothing yet

Setup never commits, branches or pushes. After a scaffold, offer the `ship` skill for the first
commit and PR once a remote exists.

## 8. Guide the user

Finish with a usage guide written for **this** project, built from
[references/usage-guide.md](references/usage-guide.md): its real feature names, repos and commands
in the examples, and only the skills its settings make useful. Show it in the reply and save the
same content as the "How we use the kit" section of `docs/development/workflow.md`.

End with the one next step that matters most (often: "open a new session so the agent loads
AGENTS.md, then try *where does the project stand?*"). Mention that **re-run setup** later re-tunes
settings and playbooks without starting over.

## Rules

- Read-only until step 6, and step 6 (or a scaffold) only after a yes.
- Never print or store a secret value: env files are checked by key name only.
- Don't commit, branch, or push as part of setup. Offer the `ship` skill if the user wants the new
  files in a PR.
- Settings live in the entry file and project specifics in playbooks — never in a kit skill. If a
  skill's behaviour doesn't fit the project, write it into the playbook (or add a setting) rather
  than editing the skill.
