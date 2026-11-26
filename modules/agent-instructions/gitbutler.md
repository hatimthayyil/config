## Version control
- Use GitButler (`but`) for every version-control read and write, in every repo. Take command syntax from the GitButler skill.
- One branch per change that lands as one unit, named `<type>/<slug>`. Its code, tests and docs go on that branch.
- Other agents work in the same checkout. Commit only your own changes, and leave their branches and commits alone.
- Commit when a change is complete and its checks pass. Use Conventional Commits. The message says what changed and why.
- Split unrelated changes into separate commits, by hunk where they share a file.
- Amend a follow-up fix into the unpublished commit it belongs to. Rewrite pushed history only when the user asks.
- Before squashing, moving or reordering commits, run `but oplog snapshot -m "<reason>"`. Undo a bad result with `but undo` or `but oplog restore`.
- Update from the target with `but pull`. When other agents' branches are applied, run `but pull --check` first, and ask before resolving conflicts.
- The user says when to push, land or open a pull request. Until then, finished work stays on its branch, and you do not ask about it. Pull requests start as drafts.
