# Question bank for a new module

Ask in this order, through the `grill` interview, and skip whatever the code, the docs, the
project's playbook or the user's notes already settle. Each line has the usual default, which
becomes the recommended answer unless the research points elsewhere. A project's
`docs/kit/epic.md` playbook replaces these defaults with the ones it has already decided once.

## 1. Scope and boundary
- **Planned now, or later?** If the roadmap puts it later, or it crosses a boundary in `AGENTS.md`,
  the default is a decision record (`docs/decisions/NNNN-<module>.md`) that scopes only this slice.
- **Which slice now, which later?** Name the later parts so the schema leaves room for them.
- **Side effects from the reference** (messages, notifications, plan limits, counters): drop them
  unless the infrastructure already exists.

## 2. Data model
- **Lookup lists** (category, type, location): reuse the project's existing lookup mechanism. A
  record links the row (foreign key) when it is filtered or grouped by it, and stores text when it
  is only displayed. Deleting a lookup row that is in use → conflict error.
- **An unclear old field:** store the simple truth and derive the label.
- **Data already on another model:** keep it there; per-event state goes on the new record.
- **Uniqueness:** which columns, case-insensitive or not, per tenant or global.

## 3. Numbering and time
- **Display number:** the project's existing numbering pattern if it has one (prefix + date +
  daily sequence, under a lock); otherwise the database id.
- **Event time:** server time at save, not editable. Offer back-dating only if the user mentions
  late entry. Which timezone defines "today" (the project's docs may already say).

## 4. Lifecycle and status
- **Status enum:** the full future flow goes in the enum now; only the first state is used until its
  part exists. Which states count as "active".
- **Edit:** which fields can change, and which are fixed after creation.
- **Delete:** hard delete for records made by mistake, a cancel status, or no delete.
- **History needed later** (for money, audit, reporting)? Record history rows now; they can't be
  rebuilt.

## 5. Concurrency and integrity
- **"Only one active X per Y":** a partial unique index plus a picker filter, giving a conflict error
  shown under the field. Derive flags (`is_available`) from data instead of storing them.
- **A picker that hides used items:** a parameter on the existing search, not a new endpoint.

## 6. Validation rules from the reference
- **Conditional requirements:** a validation error under the field, plus an inline way to fix it.
- **Expiry and limits:** warn or block. Default: warn.

## 7. Permissions
- New permission keys for the module (view, create, edit, delete, export) in the project's existing
  permission model, if it has one; which default roles get them; how existing tenants receive them.
- Setup lists: readable by any member, changed by whoever manages settings.

## 8. Screens
- **Form:** the exact field list. Default: the reference's core fields only.
- **After save:** which actions (view, add another, back to list, print).
- **List:** columns, filters, search fields, empty state.
- **Detail:** sections, actions menu, when each button shows.
- **Where else it appears:** navigation, a badge or action on a related page, a dashboard tile,
  settings tabs. Default: cards and dialogs on an existing page over new navigation.
- **Reference screen** for each new screen: propose the existing one it copies; ask only when two fit.

## 9. Documents and exports
- **Header and layout:** reuse the project's existing document template.
- **Content beyond the sample:** signatures, prices, who prepared it. Hide empty rows and sections.

## 10. Split, owners, waits, priority (always last)
- **Split:** one sub-issue per part (default), one per person per wave, or a single ticket.
- **Owners:** one per sub-issue, building it end to end; the tracker gets everyone involved.
- **Waves and waits:** a part waits for any part whose files it edits; the part with the migration
  merges first. Which waits are hard (become blocked-by links).
- **Priority** of each part, when the project uses priorities.
- **Then:** file now, or show the drafts first.
