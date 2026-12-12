# AI Engineering Kit

A **token-efficient, context-routed engineering workflow** for building software with AI coding agents —
whichever one you use. The skills are plain [Agent Skills](https://agentskills.io) folders and your
project's instructions live in one `AGENTS.md`, so the same kit runs in Claude Code, the Claude desktop
app, Codex, Gemini CLI, and any other tool that reads those open formats.

Instead of re-explaining your architecture, conventions, and roadmap every time, you keep a small
knowledge base in your repo and let a set of skills route each task to the *minimum* context it needs —
then implement, verify, and update only what changed.

**Nothing in the skills is tied to one product.** Install the kit, open any project — an empty
folder, a prototype, or a large codebase mid-flight — and say *"set up the kit"*. The `setup` skill
scans and analyses the code, **grills you round by round** on everything it can't detect (product,
branch model, commands, rules, tickets, UI floor), and writes the project's `AGENTS.md`, its **Kit
settings**, a compact `docs/`, and a **playbook per skill** (`docs/kit/<skill>.md`) that tailors every
skill to that project. In an empty folder it first offers stack and framework options and scaffolds
the starting code base with the frameworks' own generators. The same kit runs a solo single-repo app
or a multi-repo product with a `develop` → `main` release flow.

Ask in plain words, or invoke a skill by name (`/ai-eng:feature` in Claude Code, `$feature` in Codex, …):

| You say | Skill | What it does |
|---|---|---|
| "Set up the kit" | `setup` | New, early or mid-flight project: scan → analyse → grill until nothing is open → show the plan → write `AGENTS.md` + Kit settings + `docs/` + per-skill playbooks, and a usage guide for *this* project. In an empty folder it offers stacks and scaffolds first. Re-run it to re-tune. |
| *(start of any task)* | `context-router` | Classifies the task and loads only the files/docs it needs. |
| "Grill me on …" | `grill` | Relentless design-tree interview: every open decision, a recommended answer each, until shared understanding. Other skills run it as their question step. |
| "Add a date filter to the orders list" | `feature` | Sync → issue and blockers → route → grill → inspect → plan → implement (with a UI design brief) → verify → review → update docs → report. |
| "Review my changes" | `review` | Quality gates on the current diff, UI and playbook gates included. |
| "The checkout API returns 500" | `debug` | Symptom → root cause → minimal fix → verify. |
| "Ship it" | `ship` | Fresh branch off the base branch → stage only the feature → verify (+ a browser walk-through when the project asks) → commit → push → linked PRs → one status comment per issue, edited in place, with its checkboxes ticked → board status. |
| "Write the team update" | `announce` | A short plain team update with PR links and check status, or the tickets just filed (output only). |
| "Where does the project stand?" | `status` | Syncs every repo to the base branch, then reports built vs planned. |
| "Sync everything" | `sync` | Every repo to its base branch in one call, dirty ones left alone, stranded merges flagged. |
| "Start the app" | `dev` | Starts, stops, or checks the dev servers the settings describe, with a preflight and health checks. |
| "Raise a ticket for …" | `ticket` | A grilled, detailed GitHub issue traced to real files, with a Design section for UI, acceptance criteria, priority and blocked-by links; optionally on a Project board. |
| "Plan the invoices module" | `epic` | Reference material → grill → a tracker plus one-owner sub-issues, linked, with waves, blocked-by links and the board. |
| "Resolve epic #158" | `epic-resolve` | Runs an epic's parts one at a time or a wave in parallel worktrees (child sessions, sub-agents, or this session), ships each on your yes. |
| "Triage these QA notes" | `triage` | Traces and classifies every finding, grills, files a tracker with one minor child and one child per major finding. Never fixes. |
| "Screenshot the orders page" | `screenshot` | Desktop, phone (and dark) captures with a browser tool, optionally on a PR after you confirm. |
| "Seed demo data" | `seed` | The project's seed command, local database only, dry run first. |
| "Modernization audit" | `modernize` | Legacy web patterns (Modern Web Guidance) sorted by your browser floor. Report only. |
| "SEO check" | `seo` | One script call over the public site; one ticket on a yes. Report only. |
| "Release" | `release` | One promote PR per repo with changes (e.g. `develop` → `main`), with resolved tickets, included PRs, migrations and deploy notes. |
| "KT me as a backend dev, half a day" | `kt` | Knowledge transfer for a new developer: asks role, experience and time, then writes `docs/onboarding/<role>.md` — the product and its journeys, the architecture with a request traced through real files, a code map, and how the team works. Every cited path is checked; refreshes from what changed. |
| "Refresh the docs" | `docs-sync` | Finds where `docs/` lag the code and makes the smallest fixes. |
| "Update the kit" | `kit-update` | Pulls the latest kit (never touches uncommitted work; detects a rewritten remote), reports what changed, and re-links new skills. |

Bundled **companion skills** from [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills)
(MIT) load only for risky work and can be turned off per project with the `companions` setting:
`test-driven-development`, `security-and-hardening`, `performance-optimization`,
`ci-cd-and-automation`.

Chains: `setup` → everything else; `ticket` → `feature` → `review` → `ship` → `announce`; big work:
`epic` → `epic-resolve`; after a QA pass: `triage`; weekly: `status` → `docs-sync`; `release` when the
base branch is ready to deploy.

## One source, thin adapters

```
skills/                       # THE KIT — one Agent Skills folder per skill, the single source of truth
  <name>/SKILL.md             #   instructions (frontmatter uses only the open spec's fields)
  <name>/scripts|references/  #   anything the skill needs travels inside its own folder
  setup/assets/               #   the project bootstrap: AGENTS.md.template (with a Kit settings
                              #   block), the CLAUDE.md / GEMINI.md shims, the docs/ scaffold
  setup/references/           #   settings.md (every Kit settings key), questions.md (the grill's
                              #   seed), playbooks.md, scaffold.md (new projects), usage-guide.md
shared/                       # scripts and references several skills need: one canonical copy,
                              #   copied into each skill by scripts/sync-shared.sh (see MANIFEST)
plugin.json                   # Agent Plugins manifest (the vendor-neutral package format)
.claude-plugin/               # Claude Code adapter — plugin.json + marketplace.json
gemini-extension.json         # Gemini CLI adapter
install/ai-eng-kit-install/   # standalone installer skill: drop it in, say "install the ai eng kit"
scripts/
  init-project.sh             # the manual route: copy the blank AGENTS.md + shims + docs/ scaffold
  install-skills.sh           # copy, link, or zip the skills for tools without a plugin install
  sync-shared.sh              # maintainer tool: copy shared/ into the skills that use it
  validate.sh                 # portability checks
AGENTS.md                     # instructions for agents working on the kit itself
```

Nothing is generated or copied per tool. Each adapter is a few lines of manifest pointing at the same
`skills/` folder, so adding support for another agent never means forking the skills.

## How it works

The skills follow one loop — *classify the task → load only the relevant files → inspect the code →
implement to the project's conventions → verify → update only the affected docs → report* — described in
[`skills/context-router/references/methodology.md`](skills/context-router/references/methodology.md).

The magic is the **`docs/` convention, one settings block, and per-skill playbooks**: your project
keeps a compact `AGENTS.md` + `docs/` (architecture, domain, api/database/frontend conventions,
features, decisions, progress). The skills read *those* to learn your project's specifics, so the same
skills adapt to any codebase. Docs are a **decision/index memory, not a copy of your code.**

**Playbooks** (`docs/kit/<skill>.md`) carry what a generic skill can't know: how an endpoint is shaped
here, which shared components a screen must use, the seed command, the board's statuses, the epic
defaults your team already decided. Every skill reads its playbook first and the playbook wins, so the
kit's skills never get forked per project — and `kit-update` keeps improving them underneath.

Workflow choices that differ between teams live in a `Kit settings` block at the end of `AGENTS.md`:

````markdown
## Kit settings

```yaml kit-settings
base-branch: develop          # where feature branches start and PRs go
release.branch: main          # the release skill opens develop → main PRs
pr-draft: false
attribution: none             # no AI attribution lines in commits or PRs
verify.backend: bash scripts/verify-ci.sh
dev.backend.cmd: npm run start:dev
dev.backend.port: 8080
tickets.repo: my-org/backend
```
````

Every key is optional: a missing one means a sensible default (PRs into the remote's default branch,
as drafts, and so on). The `setup` skill writes the block from what it detects plus your answers;
[`skills/setup/references/settings.md`](skills/setup/references/settings.md) lists every key. When a
project needs the kit to behave differently, it adds a setting or a playbook line, not a fork of a
skill.

## Install the skills

**Easiest: let your agent install it.** Drop the standalone installer skill into Claude Code once:

```bash
mkdir -p ~/.claude/skills/ai-eng-kit-install && curl -fsSL \
  https://raw.githubusercontent.com/Anasmomin143/ai-eng-kit/main/install/ai-eng-kit-install/SKILL.md \
  -o ~/.claude/skills/ai-eng-kit-install/SKILL.md
```

Then, in Claude Code, say **"install the ai eng kit"** (or type `/ai-eng-kit-install`). The
[`ai-eng-kit-install`](install/ai-eng-kit-install/SKILL.md) skill asks which agent you use and how
widely to install (just you, or the whole team through the project's settings), checks git and the
CLIs, installs the plugin, checks it loaded, and hands off to `setup`. For Codex, Gemini CLI and other agents it clones the kit and links the
skills instead. Other agents can use the same file: put it wherever that agent reads skills.

Or install by hand. Pick the tool you use; they all load the same `skills/` folder.

### Claude Code — terminal, the desktop app's Code tab, IDE extensions, web

```
/plugin marketplace add Anasmomin143/ai-eng-kit
/plugin install ai-eng@ai-eng-kit
```

Skills are namespaced `/ai-eng:<skill>`. To enable it for a whole team, add this to the project's
`.claude/settings.json`:

```json
{
  "extraKnownMarketplaces": {
    "ai-eng-kit": {
      "source": { "source": "github", "repo": "Anasmomin143/ai-eng-kit" }
    }
  },
  "enabledPlugins": {
    "ai-eng@ai-eng-kit": true
  }
}
```

Try it from a checkout without installing: `claude --plugin-dir .`

### Gemini CLI

```bash
gemini extensions install https://github.com/Anasmomin143/ai-eng-kit
```

The extension bundles the skills; Gemini activates one when a task matches its description (`/skills list`
shows them).

### Codex, and any agent that reads a skills directory

Copy the skills into the directory the agent scans. `.agents/skills` is the cross-tool convention —
Codex, Gemini CLI, and Antigravity all read it in the project folder (Codex and Gemini CLI also read
`~/.agents/skills` for every project):

```bash
scripts/install-skills.sh --user              # ~/.agents/skills — every project on this machine
scripts/install-skills.sh --project ~/my-app  # ~/my-app/.agents/skills — commit it to share with the team
scripts/install-skills.sh --dest DIR          # any other skills directory your tool documents
```

Add `--link` to symlink instead of copy, so a `git pull` in this checkout updates the skills everywhere.
In Codex, invoke a skill with `$feature`, or just describe the task.

### Claude desktop / claude.ai chat

```bash
scripts/install-skills.sh --zip               # dist/<skill>.zip, one per skill
```

Upload the ones you want under **Customize → Skills** (code execution must be enabled). Most of these
skills drive git and a shell, so a chat without access to your repo can only use the reasoning ones;
for real work, open the project in the desktop app's Code tab and use the plugin above.

### Anything else

If your tool has no skills support at all, it can still follow the workflow: point it at the file, e.g.
*"read `skills/feature/SKILL.md` from the ai-engineering-kit and follow it for this task"*.

> **What has been run where.** Claude Code installs the plugin from this layout and loads every
> skill. The Gemini CLI, Codex, and Antigravity routes follow those tools' published docs and the open specs
> ([Agent Skills](https://agentskills.io/specification), [Agent Plugins](https://agent-plugins.org)),
> and `scripts/validate.sh` keeps the skills inside those specs — but they have not been run end to end
> in those tools yet. If one misbehaves, please open an issue.

## Companion tools

Two outside projects round the kit out. Each is optional; the kit works without them.

| Tool | What it adds | How it is wired in |
|---|---|---|
| [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) (MIT) | TDD, security hardening, performance, and CI/CD workflows | **Bundled** under `skills/` (from release 0.6.12, with their LICENSE), with the TDD and security `description` lines narrowed so they load for risky work instead of on every change. Turn them off per project with the `companions` setting. The rest of the pack overlaps the kit's skills and the agents' built-in review tools. |
| [Graphify](https://github.com/Graphify-Labs/graphify) (Apache-2.0 / MIT) | A queryable map of the code | The `context-router` skill queries `graphify-out/graph.json` when one exists. You build the graph; nothing builds it for you. |

**Graphify** (Python 3.10+)

```bash
uv tool install graphifyy==0.9.76  # the tested version; the package name has two y's
graphify extract . --code-only     # local tree-sitter parse: no API key, nothing leaves the machine
```

Keep `--code-only`. Without it, Graphify sends docs and images to whichever model provider has an API key
in your environment.

Run it in the folder your agent opens and add `graphify-out/` to `.gitignore`. Graphify skips whatever
`.gitignore` excludes. Put anything else agents should skip in a `.graphifyignore` (same syntax): generated
code, and the vendored or demo directories your entry file names. Unignored generated code drowns the
results. After pulling changes, refresh with `graphify update .` (code only, no LLM). Skip
`graphify install` and `graphify <agent> install`: they add hooks and append rules to `CLAUDE.md` /
`AGENTS.md`, and the context router already uses the graph.

**Not included: Ponytail.** Its useful part, a short "simplest thing that works" checklist, is built in
instead: it is rule 1 of the `AGENTS.md` template, and the `review` skill flags what could be deleted.
That costs no plugin, no hooks, and about 100 tokens instead of about 2k per session.

**Not included: OmniRoute.** Out of the box it sends prompts to keyless third-party providers, and its
subscription pooling and TLS impersonation break providers' terms, so it does not fit proprietary or
regulated code.

## One root folder, every agent, nothing to sync

The setup the kit is built for: one root folder on your machine that holds your project's repos **and** a
checkout of this kit. You open that same folder in whichever agent you want to use.

```
my-project/                   # open THIS folder in Claude Code, Codex, Antigravity, Gemini CLI, …
├── AGENTS.md                 # the one entry file (CLAUDE.md / GEMINI.md just import it)
├── docs/                     # the knowledge base
├── .agents/skills/           # read by Codex, Gemini CLI, Antigravity
├── .claude/skills/           # read by Claude Code
├── ai-engineering-kit/       # this repo, cloned here
└── backend/  webapp/  …      # your repos
```

Clone the kit into the root under its usual folder name:

```bash
git clone https://github.com/Anasmomin143/ai-eng-kit.git ai-engineering-kit
```

**Link the skills to the checkout instead of copying them:**

```bash
ai-engineering-kit/scripts/install-skills.sh --project . --link
```

That fills `.agents/skills/` with links into `ai-engineering-kit/skills/`. For Claude Code, add the
checkout as a local marketplace, which it reads in place rather than caching:

```
/plugin marketplace add ./ai-engineering-kit
/plugin install ai-eng@ai-eng-kit
```

Now every agent reads the same files, so:

- **On your machine, nothing needs syncing.** Change a skill while working in Claude Code and it is
  already changed for Antigravity and Codex — no commit, no push, no pull. An agent that is already
  running picks it up in a new session (or after reloading its skills).
- **Other machines get it through git.** Commit and push the kit; a teammate then asks their agent to
  *update the kit* (the `kit-update` skill), which pulls the checkout and links any skills that are new.
- **Copies are the exception.** A plugin installed from GitHub, a Gemini extension, skills copied
  without `--link`, and uploaded zips are snapshots. They change only when updated — `kit-update`
  tells you the command for each.

A project's **own** skills (ones you wrote for that project, not the kit's) get the same treatment from
`scripts/init-project.sh --adopt .`: each skill folder under `.claude/skills` or `.agents/skills` is
linked into the other, so every agent sees it. Re-run it after adding a skill.

## Adopt it in your project

1. Install the skills for your tool (above).
2. Open the project (one repo, the root folder that holds several, or an **empty folder** for a new
   project) in your agent and say **"set up the kit"**. The `setup` skill:
   - explains what it will do and asks if you have questions first;
   - scans the project, read-only: repos, remotes, branches and where merged PRs went, stack and
     package managers, scripts, CI steps, migrations, env key names, the project's stage and work in
     flight (branches ahead, open PRs and issues, boards), existing `CLAUDE.md` / docs / skills,
     installed CLIs;
   - reads a few representative files per area (handlers, screens, schema, tests) to learn the
     conventions;
   - **grills you** round by round until nothing is open — product and boundaries, what is in
     flight, repos and excluded code, branches and PR style, commands and verification, auth and
     tenancy rules, tickets, board and priorities, UI floor and evidence, demo data, public site —
     each question with the detected answer as the recommendation;
   - in an **empty folder**, grills the product first, offers 2–3 stacks with a recommendation,
     checks each generator's current flags, scaffolds the code base, and proves it lints, tests and
     builds before writing anything else;
   - shows the exact files it will add or change, and writes nothing until you say yes;
   - writes `AGENTS.md` (or adopts your existing `CLAUDE.md`), the Kit settings, the shims, only the
     `docs/` files your project needs, and a **playbook per skill** in `docs/kit/`;
   - finishes with a **usage guide written for your project** (also saved in
     `docs/development/workflow.md`).
3. Start asking for features, fixes, reviews, tickets, epics and status. When your workflow changes (a
   new repo, a new branch model), say **"re-run setup"** to re-tune the settings and playbooks.

**Manual route.** `scripts/init-project.sh /path/to/your-repo` copies the blank scaffold (it never
overwrites a file; `--skills` also vendors the skills into the repo's `.agents/skills`). Fill in
`AGENTS.md`, its Kit settings, `docs/` and the playbooks from your **actual code**, keeping them small.
The worked block in [`skills/setup/references/settings.md`](skills/setup/references/settings.md) shows
a full settings block for an invented two-repo product.

### One entry file for every agent

| Tool | How it gets your project's instructions |
|---|---|
| Codex and most other agents | read `AGENTS.md` directly |
| Claude Code | `CLAUDE.md` is one line, `@AGENTS.md` (recent versions also read `AGENTS.md` on their own when there is no `CLAUDE.md`) |
| Gemini CLI | `GEMINI.md` is one line, `@./AGENTS.md` (or set `context.fileName` to `AGENTS.md` in its settings) |
| Chat apps | paste `AGENTS.md` into the project's custom instructions |

You edit `AGENTS.md` only; the shims never change.

### Already using the kit with `CLAUDE.md`?

Everything keeps working — the skills read whichever entry file the project has. To open the project
to other agents:

```bash
scripts/init-project.sh --adopt /path/to/your-repo
```

That moves `CLAUDE.md` to `AGENTS.md`, leaves the one-line shim in its place, and links the project's
own skills from `.claude/skills` into `.agents/skills` so other agents find them. In Claude Code, update
the plugin (`/plugin marketplace update ai-eng-kit`): it moved from `plugins/ai-eng/` to the repo
root in 0.3.0, and the skill names (`/ai-eng:feature`, …) are unchanged. Then say *"re-run setup"*:
it adds the Kit settings block to the existing `AGENTS.md` without rewriting your rules.

A project that already has its own hand-written skills keeps them: setup links each across agents,
and offers to fold the project-specific parts of any that overlap the kit's skills into playbooks, so
one set of generic skills serves every agent.

## Contributing skills

The rules that keep a skill portable — spec-only frontmatter, no tool-specific substitutions, everything
the skill needs inside its own folder (shared scripts are copied in from `shared/`), no product names —
are in [`AGENTS.md`](AGENTS.md), and `scripts/validate.sh` enforces them:

```bash
bash scripts/validate.sh
```

## Design principles

Inspect before modifying · reuse before creating · minimum context · progressive disclosure · code before
docs for current behavior · docs for decisions, not code duplication · tests proportional to risk · no
speculative features · no silent architecture changes · one source of truth, no per-tool forks.

## License

MIT — see [LICENSE](LICENSE).
