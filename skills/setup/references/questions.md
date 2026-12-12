# Setup question bank

The seed for the `grill` interview setup runs. Ask in this order, one round per section, up to 4
questions per round, then keep asking the follow-ups each answer opens until nothing is open. **Skip any question the scan
already answered**: turn it into a "detected X, right?" check inside the round, or drop it entirely when
the evidence is overwhelming. Phrase every question with this project's real names. The *(→ key)*
notes say where each answer goes: a `Kit settings` key, or a section of the entry file or a doc.

Each question lists its usual options. Put the detected or most common one first as the
recommendation, and always accept "skip / you decide" (use the default and say so).

---

## Round 1 — The product (always ask; the scan can't know this)

1. **What is it, in one or two sentences, and who uses it?** Free text. Offer a draft built from the
   READMEs and package descriptions for them to correct. *(→ entry file: one-line description,
   "What this is")*
2. **What stage is it at?** Prototype / MVP being built / live with users / mature, mostly
   maintenance. *(→ "What this is"; also sets how strict the testing expectations are)*
3. **What is deliberately out of scope for now?** Things agents must not add without a decision
   (e.g. "no RBAC in V1", "single-tenant", "no background jobs", "no new infra"). Offer examples
   from what the code clearly doesn't have yet. *(→ "Boundaries")*
4. **Name the main feature areas** (users would recognise them: "appointments", "billing"). Offer the
   list read off routes, pages, or modules. *(→ `docs/features/*.md`, `progress/state.md`)*

## Round 1b — Where the project is now (adopt mode; skip for a fresh scaffold)

1. **What is in flight?** Show the open PRs, branches ahead of the base branch and open issues the
   scan found. Which are active, which are stale? Should `docs/progress/state.md` record the active
   ones? *(→ `progress/state.md`)*
2. **What is done, what is next?** Offer the feature list read off the code, marked built or
   partial, and ask for the next 3–5 priorities. *(→ `progress/state.md`, `features/*.md`)*
3. **What hurts today?** Slow tests, flaky CI, a module nobody wants to touch, docs that lie. These
   become rules, gotchas in playbooks, or tickets later. *(→ entry file, playbooks)*
4. **Existing agent instructions or project skills** the scan found: keep as they are, merge into
   `AGENTS.md`, or fold into playbooks? *(→ adopt plan)*

## Round 2 — Repos and layout

1. **Which repos does the workflow cover?** Confirm the detected list. Ask about each sibling folder
   that isn't obviously product code (a roadmap repo, a website, the kit checkout itself). *(→
   `repos`, the repo table)*
2. **Is any code not "the product"?** Vendored UI templates, generated clients, demo pages,
   archived folders, examples. Name the candidate folders you saw. This is the biggest token saver.
   *(→ `exclude`, plus the sentence in "Repositories / layout")*
3. **For a monorepo, which apps and packages matter**, and how do they depend on each other?
   *(→ repo table, `architecture/overview.md`)*
4. **Where do plans live?** A roadmap repo, issues, a board, a doc, nowhere. *(→ `progress/state.md`
   pointer, `tickets`)*

## Round 3 — Git and pull requests

1. **Which branch do feature PRs target?** Options from the long-lived branches found, with the
   merged-PR counts. If one repo differs (a docs repo on `main` only), offer a per-repo override.
   *(→ `base-branch`, `base-branch.<repo>`)*
2. **Is there a release / promote flow?** e.g. "PR `develop` → `main` to deploy". Detected promote
   PRs make this a confirmation. Options: yes, `<base>` → `<branch>` / no, merging to the default
   branch *is* the release / releases are tags. *(→ `release.branch`, `release.order`)*
3. **PRs open as drafts or ready for review? Reviewers to request?** Show the draft ratio found.
   *(→ `pr-draft`, `pr-reviewers`)*
4. **Commit and PR attribution: may AI tools add "Co-Authored-By" or "Generated with" lines?** Show
   whether the history has any. Options: never (strip them) / leave the tool's default. Also confirm
   the commit style (conventional `type(scope): summary` vs plain), and the branch prefix
   (`feature/`, `feat/`, `<name>/`). *(→ `attribution`, `commit-style`, `branch-prefix`; "Engineering
   rules" git line)*

## Round 4 — Commands and verification

1. **How do you run the app locally?** One line per server: folder, command, port. Prefill from the
   `dev`/`start` scripts and the port hints. Also ask what must be true first (a database running,
   `.env` keys, migrations applied) and how to tell it's healthy (an URL plus the status it should
   answer; a 401 from an auth-guarded route proves both up and guarded). *(→ `dev.<name>.*`,
   `app-url`, "Key commands")*
2. **What does CI check, and is there one command that mirrors it locally?** Show the CI `run:`
   lines found. If there's no mirror script, offer to put the exact command list in `verify.<repo>`.
   Warn if the only lint script auto-fixes (`--fix`) and ask for the check-only form. *(→
   `verify.<repo>`)*
3. **How are migrations created and applied?** And is there seed or demo data? Only when a database
   was detected. *(→ "Key commands", `database/conventions.md`, `dev.<name>.preflight`)*
4. **Should user-visible changes be walked through in a browser before shipping?** Only when there is
   a web UI. Options: yes, in a browser-automation tool when one is available / no, tests are enough.
   Ask how sign-in works locally, since the agent must never type credentials. *(→ `ui-check`,
   "Testing expectations")*

## Round 5 — Rules that must hold on every change

1. **How do requests get authenticated?** Prefill from the auth library found (Clerk, NextAuth,
   Passport, sessions, JWT). *(→ "Auth & access")*
2. **Is the data split by tenant, organisation, or owner? What is the rule every query must
   follow?** e.g. "every query filters by `organizationId` taken from the guard, never from the
   body". This becomes a review gate. Options: multi-tenant (describe the key) / per-user
   ownership / single-tenant. *(→ "Auth & access", Engineering rule 3, Definition of Done)*
3. **Contract and style conventions agents keep getting wrong?** API casing, response envelope,
   error shape, pagination, import style, file naming. Offer what you saw in two sampled handlers.
   *(→ Engineering rule 4, `api/conventions.md`, `frontend/conventions.md`)*
4. **Sensitive data:** personal, health, payment? Anything that must never reach logs or fixtures?
   *(→ Engineering rule 6, `review` gates via the entry file)*

## Round 6 — Tickets, testing depth, docs

1. **Where do tickets live?** GitHub issues in one repo (which?), in the repo the work touches, or
   another tracker. And is there a GitHub Project board new tickets should land on (owner and
   number)? Show the labels found and confirm which mean bug and feature. *(→ `tickets`,
   `tickets.repo`, `tickets.labels`, `tickets.board`)*
2. **How much testing do you expect?** Options: tests for risky logic only / tests for every
   change / mostly manual for now. Name the frameworks found per repo, and any layer without tests.
   *(→ "Testing expectations")*
3. **Which docs should setup write now?** Offer the list that fits the project (a frontend-only app
   needs no `database/conventions.md`) and whether to fill them all now or area by area. Ask if
   there's a human-facing API reference (a README endpoint table) to keep in sync.
   *(→ `docs/`, `docs.api-reference`)*
4. **Anything else the agent should always or never do here?** Free text; the catch-all for house
   rules. *(→ "Engineering rules")*

## Round 7 — Tickets and the board, in depth (only when tickets are on GitHub)

1. **Board statuses:** when the board has a Status field, which option means picked up, in review,
   and ready to test? Show the options found. *(→ `tickets.status.picked|review|ready`)*
2. **Priorities:** must every ticket carry a priority label? Show priority-like labels found.
   *(→ `tickets.priority`, `tickets.priority-prefix`)*
3. **The team:** whose GitHub logins own work (offered when epics and triage assign parts)? Must every
   bundled issue have an owner? *(→ `tickets.owners`, `tickets.owners-required`)*
4. **Big work:** are new modules planned as a tracker with sub-issues (the `epic` skill), and are QA
   findings filed as a batch (`triage`)? Any house defaults for those (a numbering pattern, the usual
   split into parts)? *(→ `epic.md` / `triage.md` playbooks)*

## Round 8 — UI and evidence (only when there is a web or mobile UI)

1. **Shared UI:** where do shared components and design tokens live, and what must never be used
   instead (raw selects, one-off colours)? Which existing screen is the best model for new ones?
   *(→ `frontend/conventions.md`, `feature.md` / `review.md` playbooks, `ui.paths`)*
2. **Browser and device floor:** the oldest browsers or devices that must work. Options: Baseline
   widely available / newly available / a specific floor ("old Android Chrome"). *(→
   `ui.browser-floor`)*
3. **Platform guidance:** look up Modern Web Guidance before building new UI elements? (Needs npx and
   network.) *(→ `ui.guidance`)*
4. **Screenshots as evidence:** which widths, dark mode or not, and do UI PRs need them?
   *(→ `screenshot.widths`, `screenshot.dark`, `ship.md` playbook)*

## Round 9 — Demo data, public site, kit extras

1. **Demo data:** is there a seed command, and how is it kept away from shared databases? Only when
   a database was detected. *(→ `seed.<repo>`, `seed.md` playbook)*
2. **Public website:** is there a marketing site that should be indexed? Its URL, its code folder,
   pages that must stay out of search, decisions already made (analytics, structured data).
   *(→ `seo.*`, `seo.md` playbook)*
3. **Companion skills:** keep TDD, security hardening, performance and CI/CD on (they load only for
   risky work), or turn some off? *(→ `companions`)*
4. **Onboarding:** will new people join soon? Which roles? Keep the default guide folder
   (`docs/onboarding/`), and is there anything every newcomer must know that the code can't show
   (who owns what, environments, access to request)? *(→ `kt.dir`, `kt.md` playbook)*
5. **Playbooks:** write a playbook for every skill the project will use now (recommended), or only for
   feature, review and debug first? *(→ `docs/kit/`)*

---

## Re-tune mode

When the project already has a `Kit settings` block, don't run the bank from the top. Show the current
block, ask what changed (new repo, new branch model, new commands, new ticket repo), re-scan, and
ask only about the keys that now disagree with the code ("`verify.webapp` runs `pnpm lint`, but
that script now auto-fixes: switch to `pnpm exec eslint .`?"). Then check each playbook's paths and
commands still exist, and offer to refresh the ones that drifted or add playbooks for skills the
project has started to use.
