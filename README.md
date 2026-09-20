# AI Engineering Kit

A **token-efficient, context-routed engineering workflow** for building software with Claude Code,
packaged as an installable plugin. Instead of re-explaining your architecture, conventions, and roadmap
every time, you keep a small knowledge base in your repo and let a set of skills route each task to the
*minimum* context it needs — then implement, verify, and update only what changed.

Short requests just work:

```
/ai-eng:feature Add a doctor fee filter
/ai-eng:debug appointment API returns 500
/ai-eng:review
/ai-eng:status
```

## What's in here

```
.claude-plugin/marketplace.json   # this repo is a Claude Code plugin marketplace
plugins/ai-eng/                    # THE PLUGIN (generic, reusable) — installs into Claude Code
  skills/                          #   context-router, feature, review, debug, status
  reference/methodology.md         #   the method + the docs/ convention the skills rely on
templates/                         # PROJECT BOOTSTRAP you copy into your own repo
  CLAUDE.md.template               #   small, stable entry point (placeholders to fill in)
  docs/                            #   the knowledge-base scaffold (one README per section)
examples/hms/                      # A WORKED EXAMPLE — a real multi-repo NestJS + Next.js product
  CLAUDE.md, docs/                 #   copy its shape and depth when filling in your own
scripts/init-project.sh           # copies the template + scaffold into a target repo
```

**Two layers, one repo:** the **plugin** (`plugins/ai-eng/`) is generic and works in any project; the
**HMS example** (`examples/hms/`) shows the same system fully filled in for a concrete product.

## How it works

The skills follow one loop — *classify the task → load only the relevant files → inspect the code →
implement to the project's conventions → verify → update only the affected docs → report* — described in
[`plugins/ai-eng/reference/methodology.md`](plugins/ai-eng/reference/methodology.md).

The magic is the **`docs/` convention**: your project keeps a compact `CLAUDE.md` + `docs/` (architecture,
domain, api/database/frontend conventions, features, decisions, progress). The skills read *those* to
learn your project's specifics, so the same skills adapt to any codebase. Docs are a **decision/index
memory, not a copy of your code.**

## Install (in a project)

**Interactive:**

```
/plugin marketplace add appzad-org/ai-engineering-kit
/plugin install ai-eng@appzad-ai-eng
```

**Team auto-enable** — add to the project's `.claude/settings.json` so everyone gets it:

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

Skills are namespaced as `/ai-eng:<skill>` (`context-router`, `feature`, `review`, `debug`, `status`).

**Try it locally before installing:**

```bash
claude --plugin-dir ./plugins/ai-eng
```

## Adopt it in your project

1. Install the plugin (above).
2. From this kit, run the bootstrapper against your repo:
   ```bash
   /path/to/ai-engineering-kit/scripts/init-project.sh /path/to/your-repo
   ```
   It copies `CLAUDE.md.template` → `CLAUDE.md` and the `docs/` scaffold in (non-destructive), and prints
   the settings snippet.
3. Fill in `CLAUDE.md` and the `docs/` files from your **actual code** — keep them small. Use
   [`examples/hms/`](examples/hms/) as a reference for shape and depth.
4. Start using `/ai-eng:feature`, `/ai-eng:debug`, `/ai-eng:review`, `/ai-eng:status`.

## Design principles

Inspect before modifying · reuse before creating · minimum context · progressive disclosure · code before
docs for current behavior · docs for decisions, not code duplication · tests proportional to risk · no
speculative features · no silent architecture changes.

## License

MIT — see [LICENSE](LICENSE).
