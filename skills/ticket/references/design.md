# Design in tickets

Every ticket, epic part or triage child that adds or changes UI (a page, card, dialog, list column,
badge, printed document, email) carries a `## Design` section after the UI layer section, so the
screen can be built without the builder making design decisions. A ticket with no UI says
`## Design` → "No UI change." A project with no UI at all drops the section.

New screens look like they were always part of the product: the same components, spacing, type
scale, colours and wording as the existing screens. **Nothing gets a new look** unless the user asks
for a redesign.

## Research before writing it

- The project's frontend docs (`docs/frontend/*.md`: conventions, design rules, tokens) and its
  shared UI folder (the entry file or `docs/frontend/conventions.md` names it). Check that a
  component, prop, variant or size exists before naming it. A missing piece (an icon, a variant)
  becomes a change in the UI layer section.
- **A reference screen for every new screen:** the existing screen, dialog or document it copies
  (layout, card, list, totals block, template). Read it and name it with its path.

## The section

```
## Design

**Reference screens:** <new screen → the existing one it copies, with its path>.

### <Screen or dialog name> (`<file>`, `<component + size>`)

<ASCII wireframe of the real layout, with realistic sample data in the product's formats (names,
numbers, dates, currency); columns aligned>

- Layout: the layout classes or structure copied from the reference.
- Each control: component, label, required or not, hint, limits, initial focus.
- Buttons: exact label, variant, who sees it (permission), when it is disabled and why.
- Every state: loading (a skeleton of the final size), empty (one line inviting the next action),
  error (field error, alert or toast, with the sentence), success (toast text).
- Exact strings: title, sub-line, toasts, confirm dialogs, error sentences.
- Narrow screen (≈390 px): how it stacks, with no horizontal page scroll.

### <Printed document or email> (`<template>`)
- The template it copies, sections, totals, and which empty rows are hidden.

### Tests (UI)
- <the UI behaviour worth a test: required fields, a conditional alert, live totals, URL filters>
```

An epic tracker carries one `## UI and design` section instead: these rules once for all parts, plus
a **screen inventory** table (new screen | part | reference screen), so each part's `## Design` only
adds its own screens.

## Defaults every UI ticket follows (unless the project's docs say otherwise)

- **Layout stays as it is.** A new card copies its neighbour's header row and padding.
- **One primary action per screen or card**: the next step. Destructive actions use the project's
  danger style and a confirmation.
- **Forms:** every input has a visible label and uses the project's shared field, date and select
  components, never raw browser defaults when shared ones exist. A server error shows under its
  field; a disabled submit says what it waits for.
- **Colour carries meaning only** (accent, success, error, warning, info); a status is never shown by
  colour alone.
- **Words:** plain user language, sentence case, active voice. A button says what happens ("Save
  changes"), and one action keeps one name through button, dialog title and toast. Errors say what
  went wrong and how to fix it. Empty states invite the next action.
- **Hierarchy:** one focal element per screen; no decoration that carries no information (all-caps
  labels, an eyebrow above every heading, gradient washes, identical cards everywhere, arrows on every
  link). Motion only answers a user action and respects reduced motion.
- **Quality floor:** works at phone width (≈390 px) with no horizontal scroll, visible keyboard focus,
  enough contrast, real loading, empty and error states, dark mode where the product has one.

## Acceptance criteria to add

- [ ] Every new screen and dialog has screenshots in its PR (the `screenshot` skill) at desktop and
      phone width (and dark mode where the product has one), next to its reference screen.
- [ ] The `review` skill's UI gates pass: shared components only, every state present.
