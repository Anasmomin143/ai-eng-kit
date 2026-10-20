---
name: setup
description: Set up the AI engineering kit in a project, or re-tune an existing setup. Scans the code (repos, stack, commands, CI, branches, existing agent files and docs), asks the user about everything it cannot detect, then writes the project's AGENTS.md, its Kit settings block, and a compact docs/ knowledge base, and finishes with a guide to using the kit in that project. Use when the user says set up the kit, install the kit in this project, onboard this repo, configure the engineering kit, or re-run setup.
license: MIT
compatibility: Needs file read/write access to the project. A shell with bash and git makes the scan automatic; the GitHub CLI (gh), when signed in, adds PR and issue history. Without a shell, inspect the same things by reading files.
allowed-tools: Read, Grep, Glob, Edit, Write, Bash(bash *setup/scripts/scan-project.sh*), Bash(git -C * log *), Bash(git -C * branch *), Bash(git -C * remote *), Bash(git mv *), Bash(ln -s *), Bash(mkdir *)
---

# Setup

Turn the kit's generic skills into this project's workflow. The project's specifics end up in two
places the other skills already read: the **entry file** (`AGENTS.md`, with `CLAUDE.md` / `GEMINI.md`
shims) holding the rules plus a `Kit settings` block, and **`docs/`** holding the knowledge base.

Work in this order and don't skip the talking: **explain → scan → ask → confirm → write → guide.**
Everything is written from the actual code plus the user's answers. Never invent a convention, a
command, or a rule the user didn't confirm.

## 0. Explain, and invite questions

Before touching anything, tell the user in a few lines what setup does and what it will leave behind,
then ask if they have questions before you start:

> I'll scan this project (read-only), then ask you a few rounds of questions about what I can't
> detect: workflow, commands, rules. Then I'll show you the exact files I plan to write. Nothing
> is written until you say yes. At the end you get a short guide to using the kit here.
> Any questions before I start?

Answer their questions plainly. If they ask how something works, explain it from this skill and the
references here. Go on only when they're ready.

## 1. Find the project root and the current state

The **root** is the folder the user opens in their agent: one repo, or a folder holding several
sibling repos (and maybe a checkout of the kit). Confirm it when it's unclear (you're inside one repo
of a multi-repo product, say).

Then pick the mode:

- **Fresh** — no entry file, or only a template with `<PLACEHOLDERS>` left.
- **Adopt** — instructions already exist (`CLAUDE.md`, `AGENTS.md`, `.cursorrules`, a README section)
  but there is no `Kit settings` block. Keep the user's content. Restructure only with their OK, and
  never drop a rule they wrote.
- **Re-tune** — a `Kit settings` block exists. Ask what they want: review and change settings, detect
  again (new repos, changed commands), fill docs that are missing, or a full redo. Do only that.

## 2. Scan (one call, read-only)

```
bash <skill-dir>/scripts/scan-project.sh <project-root>
```

`<skill-dir>` is the folder this `SKILL.md` was loaded from: the script is
[scripts/scan-project.sh](scripts/scan-project.sh). It prints repos, remotes, long-lived branches,
where merged PRs went, draft habits, commit style, AI-attribution lines, manifests, package managers,
scripts, frameworks, test/lint tools, migrations, env key **names**, ports, CI steps, existing agent
files and docs, and the installed CLIs. Without a shell, gather the same facts by reading files.

Then read only what the scan points at to fill the gaps: the existing entry file(s), the README of
each repo, one CI workflow, and the `package.json` (or equivalent) of each app. Don't read source
code yet.

Show the user a **short summary of what you detected**: 8–15 lines, grouped as repos and
branches, stack per repo, commands found, CI, and existing docs and agent files. Ask them to correct
anything wrong. A wrong detected fact is worth more to fix now than any question.

## 3. Ask, in rounds

The question bank is [references/questions.md](references/questions.md). Rules:

- **Ask only what the scan didn't settle.** When it found an answer, offer it as the recommended
  option ("`develop` — 27 of the last 30 merged PRs went there") instead of asking an open question.
- **Rounds of up to 4 questions**, in the order of the bank, one topic per round. Use the
  environment's multiple-choice question tool when there is one. Otherwise ask numbered questions in
  plain text with the options listed. Then **stop and wait** for the answers.
- Every question offers a sensible default and lets the user say "skip" or "you decide". When they
  skip, use the default and say which one you used.
- Questions come from this project: name its real repos, branches, scripts and folders.
  "Is `webapp/components/mosaic/` vendored template code agents should skip?", not "Do you have
  vendored code?"
- Usually 4–6 rounds; a small single-repo project might need 2. Skip rounds that don't apply.
- If an answer contradicts the code ("we use Jest" but only Vitest is installed), say so and ask
  which is true.
- **When you're unsure, ask.** A short clarifying question beats a wrong rule in the entry file.

## 4. Confirm the plan

Show the plan before writing:

- the files you'll **add**, the files you'll **change** (with what changes), and the files you'll
  **leave alone**;
- the full `Kit settings` block you'll write;
- which `docs/` files you'll create and which you'll skip (only the ones this project needs).

Write only after the user says yes. If they want changes, revise and show the plan again.

## 5. Write

All writes are non-destructive: never overwrite a file the user wrote without showing the change
first.

1. **Entry file.** Start from [assets/AGENTS.md.template](assets/AGENTS.md.template). Fill every
   section from the scan and the answers; delete the sections that don't apply; leave **no**
   `<PLACEHOLDER>`. Keep it under ~200 lines, with detail going to `docs/`. In **adopt** mode, move
   `CLAUDE.md` to `AGENTS.md` with `git mv` (ask first), keep the user's text, and fit it into the
   template's sections.
2. **Kit settings block.** Under `## Kit settings` in the entry file, write only the keys that differ
   from the defaults, plus `settings-version: 1`. The schema and defaults are in
   [references/settings.md](references/settings.md). The fence's info string must be exactly
   `yaml kit-settings`.
3. **Shims.** Add `CLAUDE.md` and `GEMINI.md` from [assets/](assets/) where absent (one line each,
   importing `AGENTS.md`). If one exists and isn't a shim, leave it alone and say so.
4. **docs/.** For each file you agreed to create, use the matching `assets/docs/*/README.md` as the
   brief. Now read the specific code that file describes (the schema for `domain/model.md`, two
   representative handlers for `api/conventions.md`, and so on) and write a **short** doc: pointers
   to real files, non-obvious rules, gotchas. Never paste code. Write `docs/progress/state.md` from
   the git log and the user's answers, and `docs/development/workflow.md` from the guide in step 6.
   For a large codebase, write the entry file and settings first, then ask whether to fill all docs
   now or one area at a time.
5. **Housekeeping**, each only with the user's OK: add `.dev-logs/` (dev skill logs) and
   `graphify-out/` to `.gitignore`. If the project has its own skills in `.claude/skills` or
   `.agents/skills`, link each into the other (`ln -s ../../.claude/skills/<name>
   .agents/skills/<name>`) so every agent sees them.
6. **Check your work.** Re-read the entry file: no placeholders left, every command you wrote exists
   (a `package.json` script, a Makefile target, a file), every path you named exists, and the
   settings block parses (one `key: value` per line, keys from the schema).

## 6. Guide the user

Finish with a usage guide written for **this** project, built from
[references/usage-guide.md](references/usage-guide.md): its real feature names, repos, and commands
in the examples. Show it in the reply and save the same content as the "How we use the kit" section of
`docs/development/workflow.md`.

End with the one next step that matters most (often: "open a new session so the agent loads
AGENTS.md, then try *where does the project stand?*"). Mention that saying **re-run setup** later
re-tunes the settings without starting over.

## Rules

- Read-only until step 5, and step 5 only after a yes.
- Never print or store a secret value: env files are checked by key name only.
- Don't commit, branch, or push as part of setup. Offer the `ship` skill if the user wants the new
  files in a PR.
- Settings live in the entry file, never in a skill. If a skill's behavior doesn't fit the project,
  add a setting (or a rule in the entry file) rather than editing the skill.
