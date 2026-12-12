#!/usr/bin/env bash
# scan-project.sh — a compact, read-only fact sheet about a project, for the setup and kt skills.
#
# Prints what can be detected without asking anyone: the repos and their remotes and branches,
# where PRs have been going, languages and package managers, scripts, frameworks, test and lint
# tools, CI, migrations, env keys (names only), existing agent files and docs, and which CLIs
# are installed. It never writes, never prints a secret value, and never runs project code.
#
# Usage: bash <skill dir>/scripts/scan-project.sh [PROJECT_ROOT]
#   (PROJECT_ROOT defaults to the current directory)
# (bash 3.2 compatible — runs on stock macOS.)
set -uo pipefail
# Read-only means read-only: no git command may take the index lock to refresh stat data.
export GIT_OPTIONAL_LOCKS=0

ROOT="$(cd "${1:-$PWD}" 2>/dev/null && pwd)" || { echo "error: no such directory: ${1:-}" >&2; exit 1; }
has() { command -v "$1" >/dev/null 2>&1; }
line() { printf '%s\n' "$*"; }
sec() { printf '\n## %s\n' "$*"; }
# First N lines of input, indented, with a marker when cut.
cap() { awk -v n="$1" 'NR<=n{print "  " $0} NR==n+1{print "  …"}'; }

# Folders never worth scanning.
PRUNE='-name node_modules -o -name .git -o -name dist -o -name build -o -name .next -o -name out -o -name coverage -o -name vendor -o -name .venv -o -name venv -o -name __pycache__ -o -name target -o -name .turbo -o -name .dev-logs -o -name graphify-out'

line "# Project scan: $ROOT"
line "scanned $(date '+%Y-%m-%d %H:%M')"

# ---------------------------------------------------------------- repos
sec "Repos"
if git -C "$ROOT" rev-parse --show-toplevel >/dev/null 2>&1 &&
  [ "$(cd "$(git -C "$ROOT" rev-parse --show-toplevel)" && pwd)" = "$ROOT" ]; then
  REPOS="."
  line "layout: single repo (the root is a git repo)"
else
  REPOS=""
  for d in "$ROOT"/*/; do [ -e "$d.git" ] && REPOS="$REPOS $(basename "$d")"; done
  REPOS="${REPOS# }"
  if [ -n "$REPOS" ]; then line "layout: multi-repo root (not itself a repo); repos: $REPOS"
  else line "layout: no git repo found (not under version control yet)"; fi
fi

for r in $REPOS; do
  dir="$ROOT/$r"; [ "$r" = "." ] && dir="$ROOT"
  g() { git -C "$dir" "$@" 2>/dev/null; }
  url="$(g remote get-url origin)"
  slug="$(printf '%s' "$url" | sed -n 's#.*github\.com[:/]\([^/]*/[^/]*\)$#\1#p' | sed 's/\.git$//')"
  def="$(g symbolic-ref --quiet --short refs/remotes/origin/HEAD)"; def="${def#origin/}"
  branches="$(g branch -r --format='%(refname:short)' | sed 's#^origin/##' | grep -vx 'HEAD' | grep -vx 'origin' |
    grep -Ex 'main|master|develop|development|dev|staging|release|production|prod|trunk' | tr '\n' ' ')"
  cur="$(g rev-parse --abbrev-ref HEAD)"
  dirty="$(g status --porcelain | wc -l | tr -d ' ')"
  line
  line "### $r"
  line "origin: ${slug:-${url:-none}}"
  line "default branch (origin/HEAD): ${def:-unknown} · long-lived branches: ${branches:-none} · current: ${cur:-?} · uncommitted: $dirty"
  # How commits are written: conventional?, and any AI attribution trailers.
  subjects="$(g log -20 --no-merges --pretty=%s)"
  if [ -n "$subjects" ]; then
    conv="$(printf '%s\n' "$subjects" | grep -cE '^[a-z]+(\([^)]*\))?!?: ')"
    total="$(printf '%s\n' "$subjects" | wc -l | tr -d ' ')"
    attr="$(g log -30 --pretty=%B | grep -ciE '^co-authored-by:.*(claude|copilot|cursor|codex|gemini|anthropic|openai)|generated with')"
    line "commits: $conv/$total of the last $total use type(scope): style · AI attribution lines in last 30: $attr"
    printf '%s\n' "$subjects" | head -n 5 | sed 's/^/  · /'
  fi
  if has gh && [ -n "$slug" ]; then
    bases="$(gh pr list --repo "$slug" --state merged --limit 30 --json baseRefName,isDraft \
      --jq 'group_by(.baseRefName) | map("\(.[0].baseRefName)×\(length)") | join(" ")' 2>/dev/null)"
    drafts="$(gh pr list --repo "$slug" --state open --limit 30 --json isDraft \
      --jq '"\(map(select(.isDraft)) | length)/\(length) open PRs are drafts"' 2>/dev/null)"
    [ -n "$bases" ] && line "merged PRs by base branch (last 30): $bases"
    [ -n "$drafts" ] && line "$drafts"
    rel="$(gh pr list --repo "$slug" --state merged --limit 50 --json baseRefName,headRefName \
      --jq '[.[] | select(.headRefName=="develop" or .headRefName=="dev" or .headRefName=="staging") | "\(.headRefName)→\(.baseRefName)"] | unique | join(" ")' 2>/dev/null)"
    [ -n "$rel" ] && line "promote PRs seen (release flow): $rel"
    issues="$(gh issue list --repo "$slug" --state all --limit 1 --json number --jq 'length' 2>/dev/null)"
    [ -n "$issues" ] && line "uses GitHub issues: $([ "$issues" -gt 0 ] && echo yes || echo 'none yet')"
    labels="$(gh label list --repo "$slug" --limit 30 --json name --jq 'map(.name) | join(", ")' 2>/dev/null)"
    [ -n "$labels" ] && line "labels: $labels"
  fi
  for f in .github/pull_request_template.md .github/PULL_REQUEST_TEMPLATE.md .github/CODEOWNERS CODEOWNERS; do
    [ -f "$dir/$f" ] && line "has $f"
  done
  [ -d "$dir/.github/ISSUE_TEMPLATE" ] && line "issue templates: $(ls "$dir/.github/ISSUE_TEMPLATE" | tr '\n' ' ')"
done

# ---------------------------------------------------------------- stack, per package
sec "Stack (per package)"
# Every manifest within 3 levels (monorepo apps/* and packages/* included), skipping build output.
manifests="$(cd "$ROOT" && eval "find . -maxdepth 4 \\( $PRUNE \\) -prune -o -type f \\( -name package.json -o -name pyproject.toml -o -name requirements.txt -o -name go.mod -o -name Cargo.toml -o -name pom.xml -o -name build.gradle -o -name build.gradle.kts -o -name Gemfile -o -name composer.json -o -name pubspec.yaml -o -name '*.csproj' -o -name mix.exs \\) -print" | sed 's#^\./##' | sort | head -n 40)"
[ -n "$manifests" ] || line "no package manifests found"

dirs="$(printf '%s\n' "$manifests" | awk -F/ 'NF{ if (NF==1) d="."; else { d=$1; for (i=2;i<NF;i++) d=d "/" $i } if (!s[d]++) print d }')"
for d in $dirs; do
  p="$ROOT/$d"; [ "$d" = "." ] && p="$ROOT"
  line
  line "### $d"
  kinds="$(printf '%s\n' "$manifests" | awk -v d="$d" -F/ 'NF{ if (NF==1) x="."; else { x=$1; for (i=2;i<NF;i++) x=x "/" $i } if (x==d) print $NF }' | tr '\n' ' ')"
  line "manifests: $kinds"

  pm=""
  for lf in pnpm-lock.yaml:pnpm yarn.lock:yarn bun.lockb:bun bun.lock:bun package-lock.json:npm poetry.lock:poetry uv.lock:uv Pipfile.lock:pipenv Cargo.lock:cargo go.sum:go Gemfile.lock:bundler composer.lock:composer; do
    [ -f "$p/${lf%%:*}" ] && pm="$pm ${lf##*:}(${lf%%:*})"
  done
  [ -f "$p/package.json" ] && pmf="$(sed -n 's/.*"packageManager":[[:space:]]*"\([^"]*\)".*/\1/p' "$p/package.json" | head -n 1)" &&
    [ -n "$pmf" ] && pm="$pm packageManager=${pmf%%+*}"
  line "package manager:${pm:- none detected}"
  [ -f "$p/pnpm-workspace.yaml" ] || [ -f "$p/turbo.json" ] || [ -f "$p/nx.json" ] || [ -f "$p/lerna.json" ] &&
    line "monorepo tooling: $(for f in pnpm-workspace.yaml turbo.json nx.json lerna.json; do [ -f "$p/$f" ] && printf '%s ' "$f"; done)"

  # Detected frameworks and tools: a word list matched against the manifests' text.
  text="$(cat "$p"/package.json "$p"/pyproject.toml "$p"/requirements*.txt "$p"/go.mod "$p"/Cargo.toml "$p"/Gemfile "$p"/composer.json "$p"/pom.xml "$p"/build.gradle* "$p"/pubspec.yaml 2>/dev/null)"
  found=""
  for pair in \
    '"next":Next.js' '"react":React' '"@angular/core":Angular' '"vue":Vue' '"nuxt":Nuxt' '"svelte":Svelte' '"@sveltejs/kit":SvelteKit' '"astro":Astro' '"@remix-run/:Remix' '"vite":Vite' '"react-native":React-Native' '"expo":Expo' '"electron":Electron' \
    '"@nestjs/core":NestJS' '"express":Express' '"fastify":Fastify' '"hono":Hono' '"koa":Koa' '"@trpc/server":tRPC' '"graphql":GraphQL' \
    '"prisma":Prisma' '"@prisma/client":Prisma' '"typeorm":TypeORM' '"drizzle-orm":Drizzle' '"mongoose":Mongoose' '"sequelize":Sequelize' '"knex":Knex' \
    '"tailwindcss":Tailwind' '"@mui/material":MUI' '"@chakra-ui/react":Chakra' '"@tanstack/react-query":TanStack-Query' '"redux":Redux' '"@reduxjs/toolkit":Redux' '"zustand":Zustand' '"@ngrx/store":NgRx' '"rxjs":RxJS' '"zod":Zod' '"class-validator":class-validator' \
    '"@clerk/:Clerk' '"next-auth":NextAuth' '"@auth/:Auth.js' '"@supabase/:Supabase' '"firebase":Firebase' '"passport":Passport' '"@auth0/:Auth0' '"stripe":Stripe' \
    '"vitest":Vitest' '"jest":Jest' '"@playwright/test":Playwright' '"cypress":Cypress' '"@testing-library/:Testing-Library' '"mocha":Mocha' \
    '"eslint":ESLint' '"oxlint":oxlint' '"@biomejs/biome":Biome' '"prettier":Prettier' '"typescript":TypeScript' \
    'django:Django' 'fastapi:FastAPI' 'flask:Flask' 'sqlalchemy:SQLAlchemy' 'alembic:Alembic' 'pydantic:Pydantic' 'pytest:pytest' 'ruff:ruff' 'mypy:mypy' 'celery:Celery' \
    'gin-gonic:Gin' 'labstack/echo:Echo' 'gofiber:Fiber' 'gorm.io:GORM' \
    'actix-web:Actix' 'axum:Axum' 'tokio:Tokio' 'diesel:Diesel' 'sqlx:SQLx' \
    'rails:Rails' 'rspec:RSpec' 'laravel/framework:Laravel' 'phpunit:PHPUnit' 'spring-boot:Spring-Boot' 'flutter:Flutter'; do
    key="${pair%:*}"; name="${pair##*:}"
    printf '%s' "$text" | grep -qiF -- "$key" && case " $found " in *" $name "*) ;; *) found="$found $name" ;; esac
  done
  line "detected:${found:- nothing recognised}"

  if [ -f "$p/package.json" ]; then
    scripts=""
    if has node; then
      scripts="$(node -e 'const s=require(process.argv[1]).scripts||{};for(const[k,v]of Object.entries(s))console.log(k+": "+v)' "$p/package.json" 2>/dev/null)"
    elif has python3; then
      scripts="$(python3 -c 'import json,sys;[print(k+": "+v) for k,v in (json.load(open(sys.argv[1])).get("scripts") or {}).items()]' "$p/package.json" 2>/dev/null)"
    fi
    [ -n "$scripts" ] && { line "package.json scripts:"; printf '%s\n' "$scripts" | cut -c1-110 | cap 25; }
  fi
  for f in Makefile justfile Taskfile.yml; do
    [ -f "$p/$f" ] && line "$f targets: $(grep -oE '^[A-Za-z0-9_.-]+:' "$p/$f" | tr -d ':' | grep -v '^\.' | head -n 15 | tr '\n' ' ')"
  done
  ls "$p"/scripts/*.sh >/dev/null 2>&1 && line "scripts/: $(cd "$p/scripts" && ls *.sh | tr '\n' ' ')"

  for m in prisma/migrations migrations db/migrate alembic/versions drizzle src/migrations database/migrations; do
    [ -d "$p/$m" ] && line "migrations: $m ($(ls "$p/$m" | wc -l | tr -d ' ') entries)"
  done
  for s in prisma/schema.prisma schema.prisma src/db/schema.ts db/schema.rb; do [ -f "$p/$s" ] && line "schema: $s"; done

  for ef in .env.example .env.sample .env.template .env.local.example; do
    [ -f "$p/$ef" ] && line "env keys ($ef): $(grep -oE '^[A-Z][A-Z0-9_]*=' "$p/$ef" | tr -d '=' | tr '\n' ' ')"
  done
  [ -f "$p/.env" ] && line ".env present (values not read)"
  ports="$( { grep -hoE '(PORT|port)[=:][[:space:]]*[0-9]{4,5}' "$p"/.env.example "$p"/.env.sample 2>/dev/null
              grep -hoE '(-p|--port)[ =][0-9]{4,5}' "$p/package.json" 2>/dev/null
              grep -hoE 'listen\(([A-Za-z_.]*\|\|[[:space:]]*)?[0-9]{4,5}' "$p"/src/main.* "$p"/src/index.* "$p"/src/server.* "$p"/main.* 2>/dev/null; } |
              grep -oE '[0-9]{4,5}' | sort -u | tr '\n' ' ')"
  [ -n "$ports" ] && line "port hints: $ports"
  for f in Dockerfile docker-compose.yml docker-compose.yaml compose.yml compose.yaml; do [ -f "$p/$f" ] && line "has $f"; done
  if [ -f "$p/docker-compose.yml" ] || [ -f "$p/compose.yml" ] || [ -f "$p/docker-compose.yaml" ] || [ -f "$p/compose.yaml" ]; then
    svc="$(cat "$p"/docker-compose.y*ml "$p"/compose.y*ml 2>/dev/null | grep -oE 'image:[[:space:]]*[a-z0-9./_-]+' | sed 's/image:[[:space:]]*//' | sort -u | tr '\n' ' ')"
    [ -n "$svc" ] && line "compose images: $svc"
  fi
done

# ---------------------------------------------------------------- CI
sec "CI"
wfs=""
for r in $REPOS .; do
  dir="$ROOT/$r"; [ "$r" = "." ] && dir="$ROOT"
  for wf in "$dir"/.github/workflows/*.yml "$dir"/.github/workflows/*.yaml; do
    [ -f "$wf" ] || continue
    case " $wfs " in *" $wf "*) ;; *) wfs="$wfs $wf" ;; esac
  done
done
for wf in $wfs; do
  on="$(awk '/^on:/{f=1;next} f&&/^[^ ]/{exit} f' "$wf" | grep -oE '^  [a-z_]+' | tr -d ' ' | tr '\n' ' ')"
  line "${wf#"$ROOT/"}  (on: ${on:-?})"
  # Each step's command: a one-line `run:`, or the first lines of a `run: |` block.
  awk '
    blk && match($0, /^[[:space:]]*/) && RLENGTH > ind && NF { if (shown < 2) print "    " substr($0, RLENGTH + 1); shown++; next }
    { blk = 0 }
    /^[[:space:]]*(- )?run:[[:space:]]*[|>]/ { blk = 1; shown = 0; match($0, /^[[:space:]]*/); ind = RLENGTH; next }
    /^[[:space:]]*(- )?run:/ { sub(/^[[:space:]]*(- )?run:[[:space:]]*/, ""); print "  " $0 }
  ' "$wf" | cut -c1-100 | head -n 14
done
for f in .gitlab-ci.yml .circleci/config.yml azure-pipelines.yml bitbucket-pipelines.yml Jenkinsfile; do
  [ -f "$ROOT/$f" ] && line "has $f"
done
[ -n "$wfs" ] || line "no GitHub Actions workflows found"

# ---------------------------------------------------------------- stage and work in flight
sec "Stage and work in flight"
# How far along the project is, so setup can pick fresh / early / mid-flight adoption.
srcfiles="$(cd "$ROOT" && eval "find . \\( $PRUNE \\) -prune -o -type f \\( -name '*.ts' -o -name '*.tsx' -o -name '*.js' -o -name '*.jsx' -o -name '*.py' -o -name '*.go' -o -name '*.rs' -o -name '*.java' -o -name '*.kt' -o -name '*.rb' -o -name '*.php' -o -name '*.cs' -o -name '*.swift' -o -name '*.dart' -o -name '*.ex' -o -name '*.vue' -o -name '*.svelte' \\) -print" 2>/dev/null | wc -l | tr -d ' ')"
line "source files: $srcfiles$([ "$srcfiles" -eq 0 ] && echo ' (empty project: setup offers to scaffold one)')"
for r in $REPOS; do
  dir="$ROOT/$r"; [ "$r" = "." ] && dir="$ROOT"
  g() { git -C "$dir" "$@" 2>/dev/null; }
  n="$(g rev-list --count HEAD)"; [ -n "$n" ] || continue
  first="$(g log --reverse --format=%cs | head -n 1)"; last="$(g log -1 --format=%cs)"
  def="$(g symbolic-ref --quiet --short refs/remotes/origin/HEAD)"; def="${def:-origin/main}"
  # Compare against the integration branch when there is one (develop & co), else the default.
  for b in develop development dev; do g rev-parse --verify --quiet "origin/$b" >/dev/null && { def="origin/$b"; break; }; done
  ahead="$(g for-each-ref --sort=-committerdate refs/heads --format='%(refname:short)' | while read -r b; do
    c="$(g rev-list --count "$def..$b")"; [ "${c:-0}" -gt 0 ] && printf '%s(+%s) ' "$b" "$c"; done | awk '{for(i=1;i<=NF&&i<=8;i++) printf "%s ", $i; if (NF>8) printf "… +%d more", NF-8}')"
  wt=""; [ -f "$dir/.git" ] && wt=" (a worktree checkout, not a separate repo)"
  line "$r$wt: $n commits, $first → $last · local branches ahead of $def: ${ahead:-none}"
  slug="$(g remote get-url origin | sed -n 's#.*github\.com[:/]\([^/]*/[^/]*\)$#\1#p' | sed 's/\.git$//')"
  if has gh && [ -n "$slug" ]; then
    prs="$(gh pr list --repo "$slug" --state open --limit 50 --json number,title,headRefName \
      --jq '"\(length) open: " + (map("#\(.number) \(.headRefName)") | .[:6] | join(", "))' 2>/dev/null)"
    [ -n "$prs" ] && line "  open PRs — $prs"
    iss="$(gh issue list --repo "$slug" --state open --limit 200 --json number --jq length 2>/dev/null)"
    [ -n "$iss" ] && line "  open issues: $iss"
  fi
done
todo="$(cd "$ROOT" && eval "find . \\( $PRUNE \\) -prune -o -type f \\( -name '*.ts' -o -name '*.tsx' -o -name '*.js' -o -name '*.py' -o -name '*.go' -o -name '*.rb' -o -name '*.java' \\) -print" 2>/dev/null | head -n 5000 | xargs grep -lE 'TODO|FIXME' 2>/dev/null | wc -l | tr -d ' ')"
line "files with TODO/FIXME: $todo"
if has gh; then
  owners="$(for r in $REPOS; do dir="$ROOT/$r"; [ "$r" = "." ] && dir="$ROOT"
    git -C "$dir" remote get-url origin 2>/dev/null | sed -n 's#.*github\.com[:/]\([^/]*\)/.*#\1#p'; done | sort -u)"
  for o in $owners; do
    boards="$(gh project list --owner "$o" --format json --jq '[.projects[] | select(.closed|not) | "\(.number): \(.title)"] | join(" · ")' 2>/dev/null)"
    [ -n "$boards" ] && line "project boards of $o: $boards"
  done
fi

# ---------------------------------------------------------------- agent files and docs
sec "Agent files and docs (at the root)"
for f in AGENTS.md CLAUDE.md GEMINI.md .cursorrules .github/copilot-instructions.md; do
  [ -f "$ROOT/$f" ] || continue
  n="$(wc -l <"$ROOT/$f" | tr -d ' ')"
  note=""
  head -n 1 "$ROOT/$f" | grep -Eq '^@(\./)?AGENTS\.md' && note=" (shim → AGENTS.md)"
  grep -q '^```yaml kit-settings' "$ROOT/$f" && note="$note (has Kit settings)"
  [ "$(grep -o '<[A-Z][A-Z0-9_]\{4,\}>' "$ROOT/$f" | wc -l | tr -d ' ')" -ge 3 ] && note="$note (still has template <PLACEHOLDERS>)"
  line "$f: $n lines$note"
done
for r in $REPOS; do
  [ "$r" = "." ] && continue
  for f in AGENTS.md CLAUDE.md; do [ -f "$ROOT/$r/$f" ] && line "$r/$f: $(wc -l <"$ROOT/$r/$f" | tr -d ' ') lines (repo-level instructions)"; done
done
if [ -d "$ROOT/docs" ]; then
  line "docs/:"
  (cd "$ROOT/docs" && find . -type f -name '*.md' | sed 's#^\./##' | sort) | cap 40
else
  line "docs/: none"
fi
for d in .claude/skills .agents/skills docs/kit; do
  [ -d "$ROOT/$d" ] && line "$d: $(for s in "$ROOT/$d"/*/; do [ -f "${s}SKILL.md" ] && printf '%s%s ' "$(basename "$s")" "$([ -L "${s%/}" ] && echo '↗')"; done)"
done
[ -f "$ROOT/.claude/settings.json" ] && grep -q 'enabledPlugins' "$ROOT/.claude/settings.json" && line ".claude/settings.json enables plugins: $(grep -oE '"[a-z0-9-]+@[a-z0-9-]+"' "$ROOT/.claude/settings.json" | tr '\n' ' ')"
[ -f "$ROOT/.mcp.json" ] && line ".mcp.json servers: $(grep -oE '"[A-Za-z0-9_-]+":[[:space:]]*\{' "$ROOT/.mcp.json" | sed 's/":.*//; s/"//' | grep -v mcpServers | tr '\n' ' ')"
for f in .graphifyignore graphify-out/graph.json; do [ -e "$ROOT/$f" ] && line "has $f"; done
kit=""
for d in "$ROOT/ai-engineering-kit" "$ROOT"/*/; do
  d="${d%/}"; [ -f "$d/skills/setup/SKILL.md" ] && [ -f "$d/plugin.json" ] && { kit="$d"; break; }
done
[ -n "$kit" ] && line "kit checkout inside the root: ${kit#"$ROOT/"}"
[ -f "$ROOT/.gitignore" ] && line ".gitignore has: $(for p in .dev-logs graphify-out .env node_modules; do grep -q "^/\{0,1\}$p" "$ROOT/.gitignore" && printf '%s ' "$p"; done)"

# ---------------------------------------------------------------- tools
sec "Tools on this machine"
t=""
for c in git gh node npm pnpm yarn bun python3 uv go cargo docker psql pg_isready lsof curl graphify; do
  has "$c" && t="$t $c"
done
line "installed:$t"
if has gh; then
  if gh auth status >/dev/null 2>&1; then
    scopes="$(gh auth status 2>&1 | sed -n "s/.*Token scopes: //p" | head -n 1)"
    line "gh: signed in${scopes:+ (scopes: $scopes)}"
  else
    line "gh: installed but not signed in (gh auth login)"
  fi
else
  line "gh: not installed — ship, ticket and release will stop at what git alone can do"
fi
exit 0
