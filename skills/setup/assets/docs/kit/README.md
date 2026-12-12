# docs/kit/ — skill playbooks

One file per kit skill this project uses (`feature.md`, `review.md`, `debug.md`, `ship.md`, …). Each
tailors that skill to this project: real paths, commands, conventions and gotchas that the generic
skill can't know. Every skill reads its playbook first, and the playbook wins where they differ.

The `setup` skill writes these from the code and your answers (its `references/playbooks.md` lists
what goes in each). Keep each short, point at real files, never paste code or secrets, and update a
playbook in the same change that alters the convention it states.
