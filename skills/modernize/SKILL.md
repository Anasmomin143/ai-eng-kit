---
name: modernize
description: Audit a web front end for legacy web-platform patterns (old APIs, polyfilled features, hand-rolled code the platform now does) with Modern Web Guidance's legacy scan, verify each finding by reading the line, sort what is left by the project's browser support floor (safe swap, needs a fallback, not worth it), and flag findings that clash with open PRs. Report only, no edits, no tickets. Use when the user asks for a modernization audit, a legacy-pattern scan, "what could we modernize", or to plan a modernization epic.
license: MIT
compatibility: Needs Node.js with npx and network access (it runs npx -y modern-web-guidance@latest). The GitHub CLI (gh) adds the open-PR clash check.
allowed-tools: Read, Grep, Glob, Bash(cd *), Bash(npx -y modern-web-guidance@latest legacy-scan *), Bash(npx -y modern-web-guidance@latest retrieve *), Bash(npx -y modern-web-guidance@latest search *), Bash(gh pr list *), Bash(gh issue view *)
---

# Modernize (report only)

Scope: the paths the user named; otherwise the project's own web front-end code (the `ui.paths`
Kit setting, else the product folders of each web repo — never the `exclude` paths, vendored or
generated code). This skill **never edits code and never files tickets**; its report can later be
planned as an epic with the `epic` skill.

**Project playbook.** If the project has `docs/kit/modernize.md` (or the folder the `playbooks` Kit
setting names), read it first: which folders count, what to skip, the browser floor in detail.

## 1. Check for clashes first

Modernizing touches shared files. List what is in flight: `gh pr list --repo <repo> --state open` for
each web repo, and any open cleanup epic the user or the playbook names. Findings in files an open
PR or open sub-issue touches are **blocked** until it merges.

## 2. Scan

Once per scope path:

```bash
npx -y modern-web-guidance@latest legacy-scan <path> --json
```

If the npm cache is read-only, set `NPM_CONFIG_CACHE` to a temporary folder. The scan only checks
the rules that can be detected without judgment (roughly a fifth of the guidance), so a clean scan
does not mean modern code. If the command fails (offline), say so and stop.

## 3. Verify every finding

Open each line and judge it against the rule's keep/drop rubric. Drop false positives, lookalikes,
code that already is the fallback, vendored code, and anything outside the scope.

Then apply the **browser floor** (the `ui.browser-floor` setting; default: Baseline *widely
available*). Sort each kept finding:

- **Safe:** the replacement is within the floor; a plain swap.
- **Needs fallback:** the replacement is newer than the floor; only worth doing with the guide's
  fallback, or not at all. Say which.
- **Not worth it:** a cosmetic gain with the risk of a visual change.

`retrieve` a finding's guide only when the rubric or the floor can't be settled without it.

## 4. Report

One table per repo, sorted Safe → Needs fallback → Not worth it:

| File:line | Rule | Bucket | Blocked by | One-line note |

Then: findings scanned vs kept vs dropped, the coverage caveat, and what is blocked by which PR or
issue. End by offering to plan it as an epic once the blockers merge; don't plan it unasked.
