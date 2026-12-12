---
name: seo
description: Check the SEO of the project's public website in one script call — robots.txt, sitemap, every sitemap page's status, title, description, canonical and noindex, unique titles, structured data, viewport, favicon, 404 handling, private pages staying noindex, https and HSTS — then list what fails with the cause in the code and the smallest fix, and file one ticket on a yes. Report only; never fixes. Use when the user asks for an SEO check or audit, "is the site still indexed", or after a release that changed public pages, titles, the sitemap or robots.
license: MIT
compatibility: Needs bash and curl, and network access to the site. Filing the ticket goes through the ticket skill (gh).
allowed-tools: Read, Grep, Glob, Bash(bash *seo/scripts/check.sh*)
---

# SEO check

Scope: the project's **public** website only (the `seo.url` Kit setting; its code is in the repo
`seo.dir` names, when set). A signed-in app should not be indexed at all; this skill doesn't audit it.
Keep it cheap: one script call, then report. Never suggest a paid tool, listing or link scheme.

**Project playbook.** If the project has `docs/kit/seo.md` (or the folder the `playbooks` Kit
setting names), read it first. It lists the decisions already made (no analytics, no blog, which
structured data to keep, …): **never suggest those again** without a new decision from the user.

## 1. Run the check (one call)

```bash
bash <skill-dir>/scripts/check.sh                 # production (seo.url)
bash <skill-dir>/scripts/check.sh <base-url>      # a preview deploy or a local server
```

`<skill-dir>` is this `SKILL.md`'s folder: [scripts/check.sh](scripts/check.sh). It reads the site
only (no sign-in, nothing changed) and prints `PASS` / `FAIL` / `WARN` / `INFO` lines. The page list
comes from the sitemap, so a new page is checked by itself. With no `seo.url` set, ask the user for
the site's URL and offer to save it as a setting.

## 2. Consoles and page speed (only when the user asks for the full check)

These need a signed-in browser, so they are not part of every run. Use a browser tool when one is
available; never type a password (if a sign-in page shows, ask the user to sign in).

- **Search console(s)** the project uses: the sitemap reads as processed; the public pages are
  indexed; no private host or noindex path is indexed.
- **PageSpeed** (mobile, each public page): LCP over 2.5 s or CLS over 0.1 on two runs is a finding.
  One slow first run after a deploy is a cold load, not a finding.

## 3. Report, ask, then file

A short table: each `FAIL` (and each step-2 finding) with its cause in the code (read only the file
the failed check points at, with `file:line`) and the smallest fix. `WARN` and `INFO` lines below
it. If everything passes, say so and stop: no ticket.

When something failed, ask once: **"File one ticket for these N SEO fixes?"** (recommended: yes). On
a yes, file **one** ticket with every fix through the `ticket` skill. A failure that is a real bug
with its own cause (a page that should not load still loading) gets its own bug ticket. Never fix
anything in this skill.
