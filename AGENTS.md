# AGENTS.md — ai-engineering-kit

Instructions for agents working **on the kit itself**. (For using the kit in a project, see
[README.md](README.md).) `CLAUDE.md` is a one-line shim that imports this file.

## What this is

A portable set of engineering-workflow skills plus the templates that bootstrap a project to use them.
The kit must work the same in every coding agent, so `skills/` is the single source of truth and every
tool-specific file is a thin manifest pointing at it.

## Layout

| Path | What |
|---|---|
| `skills/<name>/` | One [Agent Skills](https://agentskills.io/specification) folder per skill. **The product.** |
| `plugin.json` | [Agent Plugins](https://agent-plugins.org) manifest (vendor-neutral). |
| `.claude-plugin/` | Claude Code adapter: `plugin.json` + `marketplace.json` (plugin root is the repo root). |
| `gemini-extension.json` | Gemini CLI adapter. |
| `skills/setup/assets/` | The project bootstrap the `setup` skill and `init-project.sh` both use: `AGENTS.md.template` (with its Kit settings block), shims, `docs/` scaffold. |
| `skills/setup/references/settings.md` | **The Kit settings schema** — every key, its default, and which skill reads it. |
| `shared/` | Files several skills need (board, blocked-by, bundle filing, repo sync, draft templates): one canonical copy each; `MANIFEST` lists which skills get a copy. |
| `scripts/` | `init-project.sh`, `install-skills.sh`, `sync-shared.sh` (copies `shared/` into skills), `validate.sh`. |

## Portability rules (the contract — `scripts/validate.sh` enforces them)

1. **Spec-only frontmatter.** A `SKILL.md` uses only `name`, `description`, `license`, `compatibility`,
   `metadata`, `allowed-tools`. Strict loaders reject anything else. `name` equals the folder name.
2. **No tool-specific syntax in a skill.** No `${CLAUDE_*}` variables, `$ARGUMENTS`, `/ai-eng:` slash
   commands, or inline shell injection. Say it in words: "the request the user made", "the `ship` skill".
3. **A skill is self-contained.** It is installed as a lone folder, so everything it needs lives inside
   it (`scripts/`, `references/`), linked by a path relative to the skill folder. Never reach into a
   sibling skill or the repo root.
4. **Name tools by capability.** "Search the code", "a browser-automation tool if one is available" —
   not one product's tool names. CLIs (`git`, `gh`) are fine; say what to do when one is missing and
   declare hard requirements in `compatibility`.
5. **The project's entry file is `AGENTS.md`**, with `CLAUDE.md` / `GEMINI.md` accepted where a project
   still keeps its instructions there. Don't hardcode one tool's filename.
6. `allowed-tools` is the spec's experimental pre-approval hint. It is written in Claude Code's rule
   syntax because that is the tool that honours it; others ignore it. Never rely on it for behavior.
7. **No per-tool copies.** Supporting another agent means adding a manifest or an `install-skills.sh`
   destination — not duplicating or generating skill files.
8. **No product in a skill.** A skill never names a product, repo, branch, port, or tracker. What
   differs between projects is a Kit settings key (documented in `skills/setup/references/settings.md`,
   with a default, and asked about in `skills/setup/references/questions.md`), a line in the project's
   playbook for that skill (`docs/kit/<skill>.md`, which every skill reads first), or a rule in the
   project's own `AGENTS.md`.
9. **Shared files live in `shared/`.** When two skills need the same script or reference, keep the one
   copy in `shared/`, list it in `shared/MANIFEST`, and run `scripts/sync-shared.sh`; never edit a
   copy inside a skill. `validate.sh` fails when a copy drifts.
10. **Every skill reads its playbook.** A new skill opens with the "Project playbook" paragraph
    (`docs/kit/<name>.md`, or the folder the `playbooks` setting names), and `setup`'s
    `references/playbooks.md` says what that playbook holds. A script that reads settings carries the same small `setting()` reader
   shown in `settings.md`; a value still in `<ANGLE_BRACKETS>` counts as unset.

## Commands

```bash
bash scripts/validate.sh                    # portability + manifest checks (CI runs this)
claude plugin validate .                    # Claude Code manifest check, if the CLI is installed
bash scripts/install-skills.sh --dest /tmp/skills-check   # smoke-test the installer
```

## Rules

- Keep skills short and procedural; move long reference material into the skill's `references/`.
- Bump `version` in `.claude-plugin/plugin.json`, `plugin.json`, and `gemini-extension.json` together.
- When a skill is added, renamed, or removed, update the table in `README.md` and the usage guide in
  `skills/setup/references/usage-guide.md`.
- When a skill starts reading a new setting, add it to `settings.md` and, if setup can't detect it, a
  question to `questions.md`.
- Scripts stay bash 3.2 compatible (stock macOS) and non-destructive by default.
- **Git:** branch off a fresh `origin/main`; open PRs as drafts; never merge or force-push unasked. No AI
  attribution in commit messages or PR descriptions: no `Co-Authored-By` trailers and no "Generated
  with" lines, whatever the agent's default. The repo has a single author.
