---
name: kt
description: Knowledge transfer for a new developer — write an onboarding guide that explains the product (what it does, users, main journeys, glossary), the architecture and code map (repos, stack, a request traced through real files, data, auth, config by key name), and how the team works (setup, tests, branches, PRs, shipping, the kit's skills). Asks the reader's role, experience and time first and sizes the guide to fit; every file it cites is checked to exist. Writes docs/onboarding/<role>.md and refreshes it later from what changed. Use when the user says KT, onboard me, onboarding guide, explain this codebase or product to a new developer, or walk me through the project.
license: MIT
compatibility: Requires a shell with git and bash for the scan and the guide check. Without one, gather facts by reading files and check every cited path by hand.
allowed-tools: Read, Grep, Glob, Write, Edit, Bash(bash *kt/scripts/scan-project.sh*), Bash(bash *kt/scripts/check-guide.sh*), Bash(git -C * log *), Bash(git -C * rev-parse *), Bash(git log *), Bash(git rev-parse *), Bash(mkdir *)
---

# KT — knowledge transfer

**Project playbook.** If the project has `docs/kit/kt.md` (or the folder the `playbooks` Kit
setting names), read it first: it is this skill tailored to the project by the `setup` skill, and
its steps, paths, commands and rules win over this file's defaults where they differ.

Goal: one written guide that gets a new developer from zero to "I know what this product is, where
things live, and how to make my first change", sized to their role and the time they have. It is a
**written guide only**: no live tour, no quiz. The template, sizing table and role lenses are in
[references/guide.md](references/guide.md).

## Rules

- **Read-only, except the guide.** Write only `<kt.dir>/<role>.md` (and the folder's `README.md`
  index). Never run project code: no installs, no builds, no starting the app. (The `dev` skill does
  that; the guide can point to it.)
- **Code wins.** Every claim about the code is checked in the code and cites a real path. When
  `docs/` says something the code contradicts, write what the code does and list the mismatch for
  the report.
- **Never guess.** What neither docs nor code answer is written as **Not found — ask the team**, with
  the question to ask.
- **Key names only.** Env and config are described by key name and purpose, never by value. No
  tokens, passwords, connection strings, customer data or personal details in the guide.
- **Link, don't copy.** Where `docs/` already explains something well, summarise in a line and link.
- **Cheap reads.** Read the entry file, the docs index and a few files per layer; never a whole repo.

## 1. Ask who it's for (one round)

Skip whatever the request already says ("KT me as a backend dev, half a day"). Ask the rest together,
with your recommendation first:

1. **Role:** `frontend` · `backend` · `fullstack` · `qa` · `product` (or another, e.g. `mobile`;
   the closest lens is used).
2. **Experience with this stack:** `new-to-stack` · `knows-stack` · `senior`. Name the stack in the
   question once you know it ("new to NestJS and Next.js?").
3. **Time they have:** `30-min` · `half-day` · `multi-day`.
4. Optionally: an area they'll work on first. It becomes the traced journey.

Then look for `<kt.dir>/<role>.md` (`kt.dir` Kit setting, default `docs/onboarding`). If it exists,
this run **refreshes** it (step 5) instead of writing a new one.

## 2. Gather the facts (a few calls)

1. Run the scan bundled with this skill, passing the project root:
   ```
   bash <skill-dir>/scripts/scan-project.sh <project-root>
   ```
   `<skill-dir>` is the directory this `SKILL.md` was loaded from. It prints repos, branches, stack,
   package scripts, test and lint tools, CI, migrations, env key names and the docs that exist —
   read-only, values never printed.
2. Read the entry file (`AGENTS.md`, or `CLAUDE.md` / `GEMINI.md`) and its Kit settings.
3. List `docs/` and read only what the guide needs: `architecture/overview.md`, `domain/model.md`,
   `progress/state.md`, the `features/*.md` for the journeys you will describe, `decisions/` titles.
   Plus each repo's `README.md`.
4. With no `docs/` (setup never ran): read the package manifests, the routing entry (route files,
   `app/` or `pages/` folder, router setup), the schema file, and the main config. Say in §1 of the
   guide that the project has no docs yet and suggest the `setup` skill.

## 3. Trace the code

Using the role's lens ([references/guide.md](references/guide.md)):
- **Pick the journeys.** 3–7 main user journeys from feature docs, routes, the nav menu or the schema.
  Trace one (two or three for `multi-day`): the area they named, else the product's most central one.
- **Follow it hop by hop.** Find the entry with Grep (the page, the route, the handler), then follow
  each call to the next layer. At each hop record the path and the function or component name: page
  → data call → API route → middleware/guard → handler → service → data access → database, and back.
- **Fill the rest** of the template's facts as you go: the code map's folders (list them, open one
  example each), auth and access, integrations, config keys, the test and run commands.
- **Note drift:** anything in `docs/` the code contradicts, and anything important with no doc.

## 4. Write the guide

Write `<kt.dir>/<role>.md` from the template in [references/guide.md](references/guide.md): the
role's order and depth, sized by the time, toned by the experience. Create the folder if needed.
End with the "Last checked" line and the `<!-- kt: … -->` marker, recording each described repo's
HEAD (`git -C <repo> rev-parse --short HEAD`).

If `<kt.dir>` now holds more than one guide, keep a short `<kt.dir>/README.md`: one line per guide
(role, time it's written for, last checked date) so the next person finds theirs.

## 5. Refresh an existing guide

When the guide already exists:
1. Run the check (step 6) first. Its `FRESH` part prints the commits since the guide was written and
   the folders that changed most; its `PATHS` part lists citations that broke.
2. Re-read only those areas, and fix what changed. Keep anything a person added by hand; change only
   what is out of date. If the reader's experience or time differs from the marker, re-size it.
3. Update the "Last checked" line and the marker. In the report, list what changed in the guide.

## 6. Check it

Run the checker bundled with this skill:
```
bash <skill-dir>/scripts/check-guide.sh <kt.dir>/<role>.md <project-root>
```
- `PATHS` lists every cited path that doesn't exist: fix the path, or drop the citation.
- `SECRETS` lists lines with what looks like a secret value: replace it with the key name.
- `FRESH` echoes the marker; every repo should read "up to date".

Fix and re-run until it exits 0. Then read the guide once as the new developer would: is the first
page enough to start, and does every section answer "where is it and why"?

## 7. Report

Briefly:
- The guide's path, who it's written for, and its sections in one line.
- The **ask the team** questions it contains, so someone can answer them in the guide.
- Doc drift found (docs that contradict the code, or areas with no doc): offer the `docs-sync` skill.
- The guide is **not committed**. Offer the `ship` skill to put it on a branch and open a PR.
