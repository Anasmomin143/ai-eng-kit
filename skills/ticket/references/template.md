# Ticket template

Fill every section from the code you read. Write "No change" for a layer the work doesn't touch, and
delete a layer section that doesn't exist in this project. Name layer sections after the project's
own repos or apps (`## backend`, `## webapp`, `## mobile`); a single-repo project uses the layers
it actually has (`## API`, `## UI`, `## Database`).

```markdown
## Summary
<1–3 lines: what and why, in user terms>

## Current behavior
<what happens today, with file:line pointers; "not reproduced yet" when that's the case>

## Expected behavior
<what should happen; numbered when there are several parts>

## <repo or layer: server / API>
<endpoints, validation, service rules, schema/migration; the project's isolation rule (from its
entry file) and the status codes. "No change" when untouched.>

## <repo or layer: client / UI>
<pages and components; UX states (loading, empty, error, success). "No change" when untouched.>

## Design
<only when the work adds or changes UI: reference screens, a wireframe per screen or dialog,
components and variants, exact strings, every state, the narrow-screen layout — see design.md.
"No UI change." when there is none; delete the section in a project without a UI.>

## Acceptance criteria
- [ ] <checkable outcome, one per line; include the main error path>

## Out of scope
<what this ticket deliberately doesn't do>
```

- **Acceptance criteria** are what the `ship` skill ticks off later, so each one has to be checkable
  by a test, a request, or a walkthrough. "Works well" isn't a criterion.
- **Blocked by.** When the ticket cannot start until another open issue is fully merged, say so as
  the Summary's last line ("Starts when #N is merged"); the skill adds the GitHub link after filing.
- A bug ticket adds **Steps to reproduce** under *Current behavior* when the steps are known.
- Keep it short. A developer should be able to start from it without asking, not read an essay.
