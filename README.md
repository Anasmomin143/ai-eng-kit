# AI Engineering Kit

A **token-efficient, context-routed engineering workflow** for building software with AI coding agents —
whichever one you use. The skills are plain [Agent Skills](https://agentskills.io) folders and your
project's instructions live in one `AGENTS.md`, so the same kit runs in Claude Code, the Claude desktop
app, Codex, Gemini CLI, and any other tool that reads those open formats.

Instead of re-explaining your architecture, conventions, and roadmap every time, you keep a small
knowledge base in your repo and let a set of skills route each task to the *minimum* context it needs —
then implement, verify, and update only what changed.

Ask in plain words, or invoke a skill by name (`/ai-eng:feature` in Claude Code, `$feature` in Codex, …):

| You say | Skill | What it does |
|---|---|---|
| *(start of any task)* | `context-router` | Classifies the task and loads only the files/docs it needs. |
| "Add a doctor fee filter" | `feature` | Route → inspect → plan → implement → verify → review → update docs → report. |
| "Review my changes" | `review` | Quality gates on the current diff. |
| "The appointment API returns 500" | `debug` | Symptom → root cause → minimal fix → verify. |
| "Where does the project stand?" | `status` | Syncs every repo (multi-repo aware, never touches dirty ones) in one script call, then reports built vs planned. |
| "Ship it" | `ship` | Fresh feature branch off the remote default branch → stage only the feature → verify → commit → push → linked draft PRs. Follows the attribution rule in your entry file. |
| "Write the team update" | `announce` | A short plain team update with PR links and check status (output only). |
| "Refresh the docs" | `docs-sync` | Finds where `docs/` lag the code (merged PRs, routes vs API table, undocumented features) and makes the smallest fixes. |
| "Update the kit" | `kit-update` | Pulls the latest kit from its remote (never touches uncommitted work), reports the version and which skills changed, and re-links new skills. |
| "Write the tests first for this billing logic" | `test-driven-development` | Red-green-refactor for correctness-critical logic; reproduces a bug with a failing test before fixing it. *(from addyosmani/agent-skills)* |
| "Is this login flow safe?" | `security-and-hardening` | Hardening for auth, access control, secrets, personal data, and dependencies (OWASP Top Ten). *(from addyosmani/agent-skills)* |
| "The patient list is slow" | `performance-optimization` | Measure first, then fix the bottleneck — N+1 queries, bundle size, Core Web Vitals. *(from addyosmani/agent-skills)* |
| "Set up CI for this repo" | `ci-cd-and-automation` | Build, test, and deploy pipelines with automated quality gates. *(from addyosmani/agent-skills)* |

Chains: `feature` → `ship` → `announce`; `status` → `docs-sync`.

## One source, thin adapters

```
skills/                       # THE KIT — 13 Agent Skills folders, the single source of truth
  <name>/SKILL.md             #   instructions (frontmatter uses only the open spec's fields)
  <name>/scripts|references/  #   anything the skill needs travels inside its own folder
plugin.json                   # Agent Plugins manifest (the vendor-neutral package format)
.claude-plugin/               # Claude Code adapter — plugin.json + marketplace.json
gemini-extension.json         # Gemini CLI adapter
templates/                    # PROJECT BOOTSTRAP you copy into your own repo
  AGENTS.md.template          #   the entry file every agent reads (placeholders to fill in)
  CLAUDE.md, GEMINI.md        #   one-line shims that import AGENTS.md
  docs/                       #   the knowledge-base scaffold (one README per section)
scripts/
  init-project.sh             # bootstrap a project: AGENTS.md + shims + docs/
  install-skills.sh           # copy, link, or zip the skills for tools without a plugin install
  validate.sh                 # portability checks (CI runs it on every PR)
  sync-hms-example.sh         # refreshes examples/hms/ from the live HMS root (--to-root: the reverse)
examples/hms/                 # A WORKED EXAMPLE — a real multi-repo NestJS + Next.js product
AGENTS.md                     # instructions for agents working on the kit itself
```

Nothing is generated or copied per tool. Each adapter is a few lines of manifest pointing at the same
`skills/` folder, so adding support for another agent never means forking the skills.

## How it works

The skills follow one loop — *classify the task → load only the relevant files → inspect the code →
implement to the project's conventions → verify → update only the affected docs → report* — described in
[`skills/context-router/references/methodology.md`](skills/context-router/references/methodology.md).

The magic is the **`docs/` convention**: your project keeps a compact `AGENTS.md` + `docs/` (architecture,
domain, api/database/frontend conventions, features, decisions, progress). The skills read *those* to
learn your project's specifics, so the same skills adapt to any codebase. Docs are a **decision/index
memory, not a copy of your code.**

## Install the skills

Pick the tool you use. They all load the same `skills/` folder.

### Claude Code — terminal, the desktop app's Code tab, IDE extensions, web

```
/plugin marketplace add appzad-org/ai-engineering-kit
/plugin install ai-eng@appzad-ai-eng
```

Skills are namespaced `/ai-eng:<skill>`. To enable it for a whole team, add this to the project's
`.claude/settings.json`:

```json
{
  "extraKnownMarketplaces": {
    "appzad-ai-eng": {
      "source": { "source": "github", "repo": "appzad-org/ai-engineering-kit" }
    }
  },
  "enabledPlugins": {
    "ai-eng@appzad-ai-eng": true
  }
}
```

Try it from a checkout without installing: `claude --plugin-dir .`

### Gemini CLI

```bash
gemini extensions install https://github.com/appzad-org/ai-engineering-kit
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

> **What has been run where.** Claude Code installs the plugin from this layout and loads all 13
> skills. The Gemini CLI, Codex, and Antigravity routes follow those tools' published docs and the open specs
> ([Agent Skills](https://agentskills.io/specification), [Agent Plugins](https://agent-plugins.org)),
> and `scripts/validate.sh` keeps the skills inside those specs — but they have not been run end to end
> in those tools yet. If one misbehaves, please open an issue.

## Companion tools

Three outside projects round the kit out. Each is optional; the kit works without them.

| Tool | What it adds | How it is wired in |
|---|---|---|
| [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) (MIT) | `test-driven-development`, `security-and-hardening`, `performance-optimization`, `ci-cd-and-automation` | Copied into `skills/` from release 0.6.12, so they install with the kit in every agent. Only the TDD and security `description` lines were narrowed, so those two load for risky work instead of on every change. The rest of the pack is left out: it overlaps the kit's own skills and the agents' built-in review tools. |
| [Ponytail](https://github.com/DietrichGebert/ponytail) (MIT) | An always-on "simplest thing that works" guardrail | Listed in this marketplace, pinned to v4.12.0. Its hooks add its ruleset to every session and subagent (needs `node`), and once suggest a statusline badge. |
| [Graphify](https://github.com/Graphify-Labs/graphify) (Apache-2.0 / MIT) | A queryable map of the code | The `context-router` skill queries `graphify-out/graph.json` when one exists. You build the graph; nothing builds it for you. |

**Ponytail**

```
/plugin install ponytail@appzad-ai-eng                                  # Claude Code
codex plugin marketplace add DietrichGebert/ponytail                    # Codex, then:
codex plugin add ponytail@ponytail
gemini extensions install https://github.com/DietrichGebert/ponytail    # Gemini CLI
```

Other agents: see its [INSTALL.md](https://github.com/DietrichGebert/ponytail/blob/main/INSTALL.md). To turn
it on for a whole team in Claude Code, add `"ponytail@appzad-ai-eng": true` to `enabledPlugins` in the
settings snippet above.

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

**Link the skills to the checkout instead of copying them:**

```bash
ai-engineering-kit/scripts/install-skills.sh --project . --link
```

That fills `.agents/skills/` with links into `ai-engineering-kit/skills/`. For Claude Code, add the
checkout as a local marketplace, which it reads in place rather than caching:

```
/plugin marketplace add ./ai-engineering-kit
/plugin install ai-eng@appzad-ai-eng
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
2. Bootstrap the project's knowledge base:
   ```bash
   /path/to/ai-engineering-kit/scripts/init-project.sh /path/to/your-repo
   ```
   It adds `AGENTS.md`, the `CLAUDE.md` / `GEMINI.md` shims, and the `docs/` scaffold. It never
   overwrites a file. Add `--skills` to also vendor the skills into the repo's `.agents/skills`.
3. Fill in `AGENTS.md` and the `docs/` files from your **actual code** — keep them small. Use
   [`examples/hms/`](examples/hms/) as a reference for shape and depth.
4. Start asking for features, fixes, reviews, and status.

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
the plugin (`/plugin marketplace update appzad-ai-eng`): it moved from `plugins/ai-eng/` to the repo
root in 0.3.0, and the skill names (`/ai-eng:feature`, …) are unchanged.

The [`examples/hms/`](examples/hms/) snapshot is a project that went through exactly this: its
instructions are in `AGENTS.md`, `CLAUDE.md` and `GEMINI.md` are the shims, and its own `hms-*` skills
sit in `.claude/skills/` with a link to each in `.agents/skills/`. Those project skills were written for
Claude Code and still use some of its syntax; the kit's own skills under `skills/` are the portable ones.

## Contributing skills

The rules that keep a skill portable — spec-only frontmatter, no tool-specific substitutions, everything
the skill needs inside its own folder — are in [`AGENTS.md`](AGENTS.md), and `scripts/validate.sh`
enforces them:

```bash
bash scripts/validate.sh
```

## Design principles

Inspect before modifying · reuse before creating · minimum context · progressive disclosure · code before
docs for current behavior · docs for decisions, not code duplication · tests proportional to risk · no
speculative features · no silent architecture changes · one source of truth, no per-tool forks.

## License

MIT — see [LICENSE](LICENSE).
