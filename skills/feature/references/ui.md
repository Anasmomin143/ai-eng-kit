# UI changes: the design brief

For a new or changed page, component, layout or styling. Skip for logic-only changes. The project's
own frontend docs (`docs/frontend/*.md`) and its playbook win over everything here.

## Plan first

- Note the screen's one job, who uses it, and a short layout sketch. Reuse existing components and
  tokens before adding any. **No new fonts, palettes or restyles of existing screens** unless asked.
- **When the issue has a `## Design` section, it is the spec:** build its wireframes, components,
  variants and exact strings as written; open each reference screen it names and copy its structure
  and classes. Where the code makes the spec impossible, follow the code and say so in the report.
- With no Design section: pick the existing screen this one should look like (its reference screen),
  and sketch the design the way the ticket skill's design rules describe.

## Platform guidance for new UI (when the `ui.guidance` setting is `modern-web-guidance`)

Before building a **new** dialog, popover, menu, form, table or other element, or new client-side
code for dates and timezones, sanitising HTML, images or page speed, look up the current platform
guide:

```bash
npx -y modern-web-guidance@latest search "<2–5 word capability>"
npx -y modern-web-guidance@latest retrieve "<id>[,<discipline id>]"
```

One capability per search, written generically ("light dismiss dialog", not the product's screen
name). Skip it for copy, renames, logic-only changes and edits to existing screens (no modernizing on
the side; that is the `modernize` skill's report). If the command fails (offline), carry on and say so.
Name the guide ids you applied in the report.

**Browser floor** (the `ui.browser-floor` setting, default Baseline *widely available*): use a
platform feature as-is only within the floor; anything newer needs the guide's fallback, and the
screen must still work without it. **The project's conventions win** over a guide (its shared
components, tokens, lazy-loading pattern, no new package).

## Defaults (apply unless the project's docs say otherwise)

- **Hierarchy:** one focal element per screen; the rest stays quiet. Lines under ~80 characters. No
  decoration that carries no information: all-caps labels, an eyebrow above every heading, one
  accented word in a heading, identical cards with one radius and shadow everywhere, gradient washes,
  arrows on every link, numbered markers on content that isn't a sequence.
- **Motion:** only what answers a user action (open, expand, confirm); respect reduced motion.
- **Quality floor:** works at phone width (≈390 px, no horizontal page scroll), visible keyboard focus,
  enough contrast, real loading, empty and error states (an empty screen invites the next action),
  dark mode where the product has one.
- **Words:** plain user language, sentence case, active voice. Buttons say what happens ("Save
  changes", not "Submit"); one action keeps one name through button, dialog and toast. Errors say what
  went wrong and how to fix it, never vaguely and never apologising.

## Front-end performance (React and similar; where the change touches hot or shared code)

In priority order: no request waterfalls (independent fetches in parallel, start them early, suspend
around slow parts); keep bundles small (direct imports instead of barrel files, lazy-load heavy UI not
needed for first paint, load analytics after hydration); dedupe client fetches; avoid wasted
re-renders (derive state during render instead of syncing it in effects, primitive effect
dependencies, functional state updates, never define components inside components, defer non-urgent
updates); render less (hoist static markup and constants, virtualise or `content-visibility` long
lists, a ternary instead of `&&` when the left side can be `0`); cheap JS (`Set`/`Map` lookups, hoisted
regexes, non-mutating sorts). Server-rendered code: authenticate server actions like API routes, cache
per request, pass minimal data to client components.

Don't refactor unrelated code for any of these.
