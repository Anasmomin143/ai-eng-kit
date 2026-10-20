# Release PR body

```markdown
## What
<1–3 lines: what this release gives users, in plain terms>

## Resolved tickets
- <owner/repo>#<n> — <issue title> (closed) · Closes <owner/repo>#<n>
  - <what part this repo shipped, and what is still open, if partial>

## Included PRs
- <owner/repo>#<n> — <PR title>
- <hash> <subject> (direct commit, no PR)

## Details
- <API / UI / behavior changes, grouped by PR, one bullet each; file or endpoint names where useful>

## Deploy notes
- Migrations: `<folder>` … run `<the project's migrate command from the entry file>`
- New env vars / dependency changes (from the script), or "none"
- Deploy order: <e.g. server first when a client needs a new endpoint>

## Tests
- <what each PR verified, from their bodies; CI result for this PR once it has run>

Pairs with <the other repos' release PR URLs>.
```

- Take the migrate command from the entry file's "Key commands". Don't assume a tool.
- Every claim comes from the script output or a PR body you read.
