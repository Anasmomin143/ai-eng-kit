---
name: ai-eng-kit-install
description: Install the AI engineering kit (the ai-eng plugin from github.com/Anasmomin143/ai-eng-kit) on this machine for Claude Code, Codex, Gemini CLI or another coding agent, check that it loaded, and hand off to the kit's setup skill. Use when the user says install the ai eng kit, install the engineering kit, set up the kit on my machine, or update or reinstall the kit.
license: MIT
compatibility: Needs a shell on the machine being set up, with git. Claude Code installs use the claude CLI (claude plugin …). Without a shell on that machine, it gives the user the exact commands to type instead.
allowed-tools: Read, Bash(claude --version), Bash(claude plugin *), Bash(git --version), Bash(git clone *), Bash(git -C *), Bash(gh --version), Bash(gh auth status*), Bash(gemini extensions *), Bash(bash *scripts/install-skills.sh*), Bash(ls *), Bash(command -v *)
---

# Install the AI engineering kit

The kit is one plugin, `ai-eng`, published from the public repo `Anasmomin143/ai-eng-kit` (its
marketplace is also named `ai-eng-kit`). Installing it gives the agent these skills: setup,
context-router, feature, review, debug, ship, announce, status, dev, ticket, release, docs-sync and
kit-update.

Work in this order: **explain → ask → check → install → verify → hand off.** Nothing is installed
until the user has answered the questions in step 1.

## 0. Explain, and invite questions

Tell the user in a few lines what's about to happen, then ask whether they have questions before
you start:

> I'll install the AI engineering kit from github.com/Anasmomin143/ai-eng-kit. First I'll ask which
> agent you use and how widely to install it, check git and the agent's CLI, run the install, and
> confirm the skills loaded. After that, "set up the kit" inside any project tailors it to that
> project. Any questions before I start?

Answer plainly. Things people often ask:

- **Is it safe?** The kit is Markdown instructions plus a few bash scripts. It adds no hooks and no
  MCP servers, and it never sends code anywhere. The scripts only run when a skill calls them.
- **What does it cost in context?** Only each skill's one-line description is loaded up front. A
  skill's full text loads when a task needs it.
- **Can I remove it?** Yes, with one command (step 6).

## 1. Ask (one round, up to four questions)

Use the environment's multiple-choice question tool if there is one. Otherwise ask numbered
questions with the options listed, and wait for the answers.

1. **Which agent(s) will use the kit?** Claude Code (recommended when you are running in it) / Codex /
   Gemini CLI / another agent that reads a skills folder (Antigravity, Cursor, …). Several can be
   picked.
2. **How widely?** (Claude Code)
   - *Just me, every project* → `user` scope (recommended).
   - *This project, for the whole team* → `project` scope. It writes `.claude/settings.json`, which
     gets committed, so teammates are offered the plugin.
   - *Just me, only this project* → `local` scope.
3. **Do you want to edit the skills yourself?** No, just use them (recommended) / Yes: I'll keep a
   git checkout of the kit and link the skills to it, so edits and `git pull` take effect live.
4. **Should the kit be able to open PRs, issues and release PRs?** That needs the GitHub CLI (`gh`)
   signed in. Yes / Not now.

Skip any question the conversation already answered. If the user isn't sure, use the recommended
option and say so.

## 2. Check the machine

Run and report in one short list:

- `git --version` (required).
- Claude Code: `claude --version`. If `claude` isn't on the PATH (the desktop app, say), the CLI
  route isn't available: go to the **typed commands** fallback in step 3.
- If question 4 was yes: `gh --version` and `gh auth status`. If `gh` is missing, give the install
  link (https://cli.github.com) and `gh auth login`. Don't install it yourself and never use `sudo`.
- Already installed? `claude plugin list --json`. Look for `ai-eng@ai-eng-kit`. Also look for the
  old marketplace name `appzad-ai-eng`, the kit's previous home.

## 3. Install

### Claude Code

```bash
claude plugin marketplace add Anasmomin143/ai-eng-kit --scope <scope>
claude plugin install ai-eng@ai-eng-kit --scope <scope>
```

- `Marketplace … already on disk` or `already installed`: both exit 0, so just report them. When it
  is already installed, offer to update instead: `claude plugin marketplace update ai-eng-kit`, then
  `claude plugin update ai-eng@ai-eng-kit`.
- **Old install found** (`ai-eng@appzad-ai-eng`): two copies would give duplicate skills. Ask, then
  run `claude plugin uninstall ai-eng@appzad-ai-eng` and `claude plugin marketplace remove
  appzad-ai-eng`.
- **Project scope:** show the user the `.claude/settings.json` change before running, and remind them
  to commit it.
- **Typed commands fallback** (no `claude` CLI, or no shell on the user's machine): give the user these
  two lines to type into the Claude Code prompt themselves, then go to step 5:
  ```
  /plugin marketplace add Anasmomin143/ai-eng-kit
  /plugin install ai-eng@ai-eng-kit
  ```

**Editing the skills** (question 3 = yes): instead of the GitHub marketplace, clone a checkout and add
it as a local marketplace, which Claude Code reads in place:

```bash
git clone https://github.com/Anasmomin143/ai-eng-kit.git <dir>/ai-engineering-kit
claude plugin marketplace add <dir>/ai-engineering-kit --scope <scope>
claude plugin install ai-eng@ai-eng-kit --scope <scope>
```

Ask where `<dir>` should be. For a multi-repo product, the folder that holds its repos is ideal: the
kit then sits next to them. If the folder already exists and is a kit checkout, don't clone again.
`git -C <dir>/ai-engineering-kit pull --ff-only` updates it, but only when it's clean.

### Gemini CLI

```bash
gemini extensions install https://github.com/Anasmomin143/ai-eng-kit
```

### Codex, and any agent that reads a skills folder

These read `~/.agents/skills` (every project) or `<project>/.agents/skills`. Clone once, then link the
skills so a later `git pull` updates them everywhere:

```bash
git clone https://github.com/Anasmomin143/ai-eng-kit.git ~/ai-engineering-kit
bash ~/ai-engineering-kit/scripts/install-skills.sh --user --link
```

Use `--project <path>` instead of `--user` for one project, or `--dest <dir>` for a tool that reads
another folder. The script never overwrites an existing skill: it reports `skip`. `--force`
replaces, so ask first.

## 4. Verify

- Claude Code: `claude plugin list --json` shows `ai-eng@ai-eng-kit`, enabled, at the chosen scope.
- Skills-folder installs: `ls ~/.agents/skills` (or the destination) lists the kit's skill folders.
- Gemini: `gemini extensions list` shows `ai-eng`.

If something failed, show the exact error line and stop. Don't retry with other methods on your own.

## 5. Load, and hand off

A running session doesn't see new skills yet. Tell the user to **type `/reload-plugins`** (Claude
Code; it has to be typed, you can't run it for them) or to start a new session. In Claude Code the
skills show up namespaced as `ai-eng:<skill>`, typed after a slash, e.g. `ai-eng:setup`.

Then hand off:

> Installed. Open (or stay in) a project and say **"set up the kit"**. It scans the project, asks you
> a few rounds of questions, and writes its AGENTS.md, Kit settings and docs. After that, ask in
> plain words: "add …", "fix …", "review my changes", "ship it", "start the app", "raise a ticket
> for …", "where does the project stand?"

If the user is in a project and has reloaded, offer to start the setup now.

## 6. Report

What was installed, for which agent, at which scope or folder, and what was skipped. Then the
commands they'll want later:

- **Update:** say "update the kit" (the kit-update skill), or `claude plugin marketplace update
  ai-eng-kit` then `claude plugin update ai-eng@ai-eng-kit`; Gemini `gemini extensions update
  ai-eng`; linked checkouts `git -C ~/ai-engineering-kit pull --ff-only`.
- **Remove:** `claude plugin uninstall ai-eng@ai-eng-kit --scope <scope>`, then optionally
  `claude plugin marketplace remove ai-eng-kit`; Gemini `gemini extensions uninstall ai-eng`;
  skills-folder installs delete the linked folders from the skills directory.

## Rules

- Never use `sudo`, never install system packages, never edit shell profiles.
- Never overwrite an existing folder, skill, or settings entry without asking.
- Project-scope installs change a committed file: show the change and let the user commit it.
- Stop at the first real error and report it; don't improvise a different install route.
