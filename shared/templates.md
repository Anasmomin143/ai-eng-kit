# Draft templates (epic and triage bundles)

Every file starts with header lines, then a line with just `---`, then the issue body.
`file-bundle.sh` reads the header:

```
title: <issue title>
owners: <github login> [<login> ...]
priority: medium              (high | medium | low; required when the tickets.priority setting is required)
label: enhancement            (optional; default: the feature label from tickets.labels)
blocked-by: {{1}} #315        (optional; only for a hard wait, see below)
---
```

Placeholders in a body: `{{T}}` = the tracker, `{{1}}` … `{{N}}` = sub-issue 01 … N. Each becomes
`#<number>` when filed. Files sort in the order of the tracker's list (`00-tracker.md`, `01-…`).

## blocked-by (GitHub "blocked by" links)

Add the line **only when the issue cannot start until another open issue is fully merged** ("starts
when {{1}} is merged"). `{{N}}` is a part of this bundle; `#<number>` is any issue outside it. The
issue then shows as blocked on GitHub and the board, and clears when the blocker closes. The body's
wave sentence says the same thing in words.

Not a hard wait, so no line:

- "runs beside / alongside", "whoever merges second rebases", "ships with";
- a wait on one PR of an issue, or on a PR being open: the link would keep the issue blocked after it
  can really start;
- a wait on something that is not an issue (an approval, a deploy, a shared key);
- an issue that is already closed.

List only direct blockers: if {{3}} waits for {{2}} and {{2}} waits for {{1}}, {{3}} lists `{{2}}`.

## 00-tracker.md

```
title: <Module>: <part 1>, <part 2>, ... (tracking)
owners: <every owner of a part>
priority: <the highest of its parts>
---
## Summary
<what the module does, 2–4 lines, in user terms>

This issue only **tracks** the work. Each part is its own sub-issue with full detail.

**Not in this epic:** <later parts>. The design leaves room for them.

## Decisions (already made, don't reopen)

| Topic | Decision |
|---|---|
| <topic> | <every answer from the question rounds> |

## Sub-issues

1. {{1}} <part 1>
2. {{2}} <part 2>

## Who does what

| Wave | <Person A> | <Person B> | Why they don't conflict |
|---|---|---|---|
| 1 | {{1}}: decision record, the single migration, permissions. Merges first | (waits) | Shared files land once |

### Rules that prevent conflicts
1. One owner per file at a time; check open PRs before editing a shared file.
2. Stay inside your sub-issue's files; note other needs on the owning sub-issue.
3. Branch late from a fresh base branch, merge early; the second to merge rebases.
4. Never hand-merge lockfiles.
5. Docs ship with the work.

## UI and design
<only when there is UI: one line — match the existing screens; the screen inventory:>

| New screen | Part | Copies (reference screen) |
|---|---|---|

## Acceptance criteria
- [ ] All sub-issues are closed.
- [ ] The whole flow works end to end (a walkthrough when the project has a UI).
- [ ] The project's isolation rule holds on every new route.
- [ ] Docs updated: <list>.

## Out of scope
- <later parts, dropped reference features>
```

## NN-<part>.md

```
title: <Module> part N: <what>
owners: <one login>
priority: <high|medium|low>
blocked-by: <{{N}} or #<number> per hard wait; leave the line out when there is none>
---
Part of {{T}}. **Owner: @<login>.** **Wave N:** <when it can start, what it waits for, who rebases>.

## Summary
## Current behavior            <real file:line pointers>
## Expected behavior           <the decisions from {{T}} that apply>
## <one section per layer>     <schema, endpoints with request/response/status codes, isolation, tests;
                                 pages, components, states, tests>
## Design                      <UI only: reference screens, wireframes, components, strings, states>
## Acceptance criteria         <checklist, including the project's verify command and the docs to update>
## Out of scope
```

## Triage bundles

The `triage` skill uses the same headers, with `01-minor.md` (every minor finding, one
`### <n>. <point>` subsection each) followed by one file per major finding.
