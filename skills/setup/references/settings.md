# Kit settings — the schema

The project-specific choices the kit's skills need (which branch PRs target, where tickets go, how to
start the app, what "verified" means) live in one fenced block in the project's entry file
(`AGENTS.md`, or `CLAUDE.md` / `GEMINI.md`), under a `## Kit settings` heading:

````markdown
## Kit settings

```yaml kit-settings
base-branch: develop
pr-draft: false
```
````

The fence's info string must be exactly `yaml kit-settings`; that is how skills and scripts find it.
The setup skill writes the block; people edit it by hand afterwards. **Every key is optional.** A
missing key means the default below, so a project with no block still works.

## Format rules

- One `key: value` per line. Keys are flat; dots group them (`dev.backend.port`). It is valid YAML,
  and a shell script can read it with `sed`, so keep it flat — no nested maps, lists or quotes.
- Lists are space-separated values: `repos: backend webapp`.
- `#` starts a comment (a whole line, or after a space at the end of a value).
- A value still in `<ANGLE_BRACKETS>` (an unfilled template placeholder) counts as unset.
- `<repo>` in a key is the repo's folder name relative to the project root (`.` for a single-repo
  project, where the root is the repo). `<name>` is any short name you choose.

## Keys

### Project and repos

| Key | Default | Meaning |
|---|---|---|
| `settings-version` | `1` | Schema version, so a later kit can migrate the block. |
| `project` | the root folder's name | Short product name used in branch slugs, PR titles and messages. |
| `repos` | auto-discover | The git repos the skills act on, space-separated (`.` = the root itself). Auto-discover means the root if it is a repo, otherwise every direct subfolder that is one. List them when some sibling folders are repos the workflow should ignore. |
| `exclude` | none | Paths agents never read unless a task is about them (vendored, template, generated, demo code). Space-separated. The entry file's prose can say why. |
| `playbooks` | `docs/kit` | Folder of per-skill playbooks (`<skill>.md`) that tailor each kit skill to this project. Skills read theirs first. |
| `companions` | `ci-cd-and-automation performance-optimization security-and-hardening test-driven-development` | The bundled companion skills this project uses. List fewer to turn some off; `none` turns all off. |
| `drafts.dir` | `.kit/drafts` | Where `epic` and `triage` write issue drafts before filing (keep it out of git). |
| `worktrees.dir` | `.worktrees` | Where `epic-resolve` puts per-issue worktrees for parallel work (keep it out of git). |

GitHub `owner/name` is never stored: scripts read it from each repo's `origin` remote.

### Git and pull requests (`ship`, `status`, `feature`, `announce`)

| Key | Default | Meaning |
|---|---|---|
| `base-branch` | the remote's default branch | Where feature branches start and what PRs target. `status` syncs repos to it. |
| `base-branch.<repo>` | `base-branch` | Per-repo override (a docs repo that only has `main`). |
| `branch-prefix` | `feature/` | Prefix for new branches. Bug fixes use `fix/` when this is `feature/`. |
| `pr-draft` | `true` | Open PRs as drafts. |
| `pr-reviewers` | none | Reviewers to request, space-separated GitHub handles or `org/team`. |
| `commit-style` | `conventional` | `conventional` (`type(scope): summary`) or `plain`. |
| `attribution` | `none` | `none`: no AI attribution lines (`Co-Authored-By`, "Generated with …") in commits or PRs, even when the agent's tool adds them by default. `tool-default`: leave whatever the tool adds. |
| `announce.ready` | `false` | `announce` also takes the PRs out of draft (`gh pr ready`) before writing the update. |

### Verification (`feature`, `review`, `debug`, `ship`)

| Key | Default | Meaning |
|---|---|---|
| `verify.<repo>` | lint + typecheck + tests found in the repo | One command, run from inside the repo, that mirrors CI (e.g. `bash scripts/verify-ci.sh`). Never an auto-fixing lint. |
| `ui-check` | `none` | `browser`: walk through every user-visible change in a browser before shipping (needs the `dev` settings below). `none`: skip. |
| `app-url` | the first dev server with a port | Where the browser walk-through starts, e.g. `http://localhost:5173`. |

### Dev servers (`dev`)

One group per server; `<name>` is what the user calls it (`backend`, `web`, `worker`).

| Key | Default | Meaning |
|---|---|---|
| `dev.<name>.dir` | `<name>` | Folder to run in, relative to the root (`.` = the root). |
| `dev.<name>.cmd` | — (required) | The start command, e.g. `npm run start:dev`, `pnpm dev`, `uvicorn app.main:app --reload`. |
| `dev.<name>.port` | none | Port it listens on. Without one, the script can start the server but not health-check or stop it by port. |
| `dev.<name>.health` | none | `URL CODE…`: the URL to poll and the HTTP codes that mean healthy, e.g. `http://localhost:8080/api/v1/me 401`. |
| `dev.<name>.env` | none | `.env` keys that must be present (checked by name in `<dir>/.env`; values are never printed). |
| `dev.<name>.install` | none | Dependency install, run only when the lockfile is newer than the last install (e.g. `npm ci`, `pnpm install --frozen-lockfile`). |
| `dev.<name>.preflight` | none | A command run before start that must succeed (DB reachable, migrations applied), e.g. `pg_isready -q && npx prisma migrate deploy`. |
| `dev.order` | the order the groups appear | Start order, space-separated names. |

### Tickets (`ticket`, `feature`, `debug`, `ship`)

| Key | Default | Meaning |
|---|---|---|
| `tickets` | `github` | `github`: GitHub issues. `none`: the project tracks work elsewhere; the ticket skill drafts the text only. |
| `tickets.repo` | `per-repo` | `owner/name` of the one repo every ticket goes in, or `per-repo` (the repo the work touches). |
| `tickets.labels` | `bug enhancement` | Labels the ticket skill picks from (first word = bug, second = feature). |
| `tickets.board` | none | `owner/number` of a GitHub Project board new tickets are added to. Needs `gh auth refresh -s project` once. |
| `tickets.status.picked` | none | Board Status a ticket moves to when `feature` or `debug` starts on it (e.g. `In progress`). Unset = no move. |
| `tickets.status.review` | none | Board Status after `ship` opens the PRs (e.g. `In review`). |
| `tickets.status.ready` | none | Board Status after `announce` (e.g. `Ready to test`). |
| `tickets.priority` | `none` | `required`: every ticket, epic part and triage child gets a priority label (high, medium or low). |
| `tickets.priority-prefix` | `priority: ` | The priority label's prefix: the label is `<prefix><level>`. |
| `tickets.owners` | none | The team's GitHub logins, space-separated, offered when `epic` and `triage` ask who owns each part. |
| `tickets.owners-required` | `false` | `true`: every bundled issue must name an owner (`file-bundle.sh` refuses one without). |

### UI (`feature`, `review`, `modernize`, `screenshot`)

| Key | Default | Meaning |
|---|---|---|
| `ui.paths` | the web repos' product folders | The project's own front-end code, space-separated (what `modernize` scans). |
| `ui.guidance` | `none` | `modern-web-guidance`: `feature` looks up the current platform guide (`npx -y modern-web-guidance@latest`) before building new UI. |
| `ui.browser-floor` | `baseline-widely-available` | The oldest browsers that must work: `baseline-widely-available`, `baseline-newly-available`, or a short phrase (`Chrome 90+ on old Android`). Features above the floor need a fallback. |
| `screenshot.widths` | `1440 390` | Viewport widths the `screenshot` skill captures. |
| `screenshot.dark` | `false` | `true`: also capture dark mode. |

### Demo data (`seed`)

| Key | Default | Meaning |
|---|---|---|
| `seed.<repo>` | auto-detect | The seed command, run inside `<repo>` (e.g. `npx tsx prisma/seed.ts`, `python manage.py loaddata demo`). Only ever run against a local database. |
| `seed.<repo>.dry-run` | none | The flag that previews without writing, when the seeder has one. |
| `seed.<repo>.keep` | none | The flag that adds on top instead of clearing first. |

### Public website (`seo`)

| Key | Default | Meaning |
|---|---|---|
| `seo.url` | none | The public site's production URL; the `seo` skill checks it. Unset = no SEO checks. |
| `seo.dir` | none | The repo or folder that holds the site's code (where fixes go). |
| `seo.site-name` | none | The brand name the home page's structured data should carry. |
| `seo.noindex-paths` | none | Paths that must stay out of search (answer with noindex), space-separated. |
| `seo.title-max` | `65` | Longest acceptable page title. |

### Releases (`release`)

| Key | Default | Meaning |
|---|---|---|
| `release.branch` | `none` | The branch releases promote into (`main`). The release PR is base `release.branch`, head `base-branch`. `none` = the project has no promote-PR flow and the release skill says so. |
| `release.draft` | `false` | Open the release PR as a draft. |
| `release.migrations.<repo>` | auto-detect | Migrations folder to report on (`prisma/migrations`, `migrations`, `db/migrate`, `alembic/versions`, `drizzle` are detected). |
| `release.order` | the order of `repos` | The order to merge and deploy in (backend before the web app that calls it). |

### Docs (`docs-sync`)

| Key | Default | Meaning |
|---|---|---|
| `docs.api-reference` | none | A human-facing endpoint table to keep in line with the routes, e.g. `backend/README.md`. |
| `docs.drift-check` | none | A script that reports doc drift; `docs-sync` runs it first. |

### Onboarding (`kt`)

| Key | Default | Meaning |
|---|---|---|
| `kt.dir` | `docs/onboarding` | Where the `kt` skill writes its guides, one per role (`<kt.dir>/<role>.md`). |

## A worked block (a two-repo product)

An invented example: an API and a web app, a `develop` → `main` release flow, issues in one repo
with a board, and a public marketing site.

```yaml kit-settings
settings-version: 1
project: Acme Orders
repos: api web site
exclude: web/src/vendor web/src/generated

base-branch: develop
base-branch.site: main
branch-prefix: feature/
pr-draft: false
attribution: none
announce.ready: true

verify.api: bash scripts/verify-ci.sh
verify.web: pnpm lint:check && pnpm typecheck && pnpm test
ui-check: browser
app-url: http://localhost:5173
ui.guidance: modern-web-guidance
screenshot.dark: true

dev.api.dir: api
dev.api.cmd: npm run start:dev
dev.api.port: 8080
dev.api.health: http://localhost:8080/health 200
dev.api.env: PORT DATABASE_URL AUTH_SECRET
dev.api.install: npm ci
dev.api.preflight: npx prisma migrate deploy
dev.web.dir: web
dev.web.cmd: pnpm dev
dev.web.port: 5173
dev.web.health: http://localhost:5173/ 200
dev.web.install: pnpm install --frozen-lockfile

seed.api: npx tsx prisma/seed.ts
seed.api.dry-run: --dry-run

tickets: github
tickets.repo: acme/api
tickets.board: acme/1
tickets.status.picked: In progress
tickets.status.review: In review
tickets.status.ready: Ready to test
tickets.priority: required
tickets.owners: alice-dev bob-dev

release.branch: main
release.order: api web

docs.api-reference: api/README.md
seo.url: https://www.example.com
seo.dir: site
seo.noindex-paths: /preview /share
```

## Reading it from a script

Every bundled script that needs a setting carries the same small reader (skills are installed as lone
folders, so it is copied rather than shared):

```bash
# setting KEY [DEFAULT] — a value from the project's `yaml kit-settings` block, or DEFAULT.
setting() {
  local f v k
  for f in "$ROOT/AGENTS.md" "$ROOT/CLAUDE.md" "$ROOT/GEMINI.md"; do
    [ -f "$f" ] || continue
    k="$(printf '%s' "$1" | sed 's/[.[\*^$/]/\\&/g')"
    v="$(awk '/^```yaml kit-settings[[:space:]]*$/{on=1;next} on&&/^```/{exit} on' "$f" |
      sed -n "s/^$k:[[:space:]]*//p" | sed 's/[[:space:]]#.*$//; s/[[:space:]]*$//' | head -n 1)"
    case "$v" in "<"*) v="" ;; esac   # an unfilled template <PLACEHOLDER> counts as unset
    [ -n "$v" ] && { printf '%s' "$v"; return; }
  done
  printf '%s' "${2:-}"
}
```
