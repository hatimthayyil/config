## Version control

Use GitButler (`but`) for version-control writes.

### Terms

- Target: the branch that holds our history, usually `main`.
- Workspace: the working directory. It holds the target with every applied branch on top.
- Branch: a series of commits that make up one piece of work and merge as one.
- Parallel: branches that can merge in any order.
- Stacked: a branch that merges after the one below it.
- Merge: a branch enters the target. When the target has a remote, the merge pushes it too.

### Workspace

The workspace is shared. Others work in it while you do, so its files, builds and tests include changes that are not yours. Work on the changes and branches your thread made, and leave the rest to whoever made them, unless I ask otherwise.

`but undo` and `but oplog restore` roll back the whole workspace, including what others have done since. To take back a step of your own, use a command that names it, such as `but uncommit <commit>`.

A branch that cannot share the workspace gets a worktree (`but worktree new <branch>`): a separate directory that holds that branch alone. One example is a branch whose half-done state would break everyone's builds.

The workspace is fluid. Until a branch merges, changes can move between its commits, commits between branches, and the branch between parallel and stacked.

### Branches

Each branch appears in our history as one merge commit. Give each piece of work its own branch: parallel when it can merge by itself, stacked when it needs another branch merged first.

A feature's code, docs and fixes are one piece of work, kept as separate commits on one branch. While the branch has not merged, the feature's later docs and fixes are new commits on it.

### Commits

Commit as you work, so that your changes sit on your branch (`but commit <files or hunks> --branch <branch>`). Until then they sit with everyone's uncommitted changes, and nothing marks whose they are.

Name the files or hunks each time. With none named, `but commit` and `but amend` commit every uncommitted change in the workspace, and `but discard` deletes them all. A named file brings every change in it, so when someone else has changed the same file, name your hunks (`but diff` lists them).

Reshape the branch as it grows so its commits read well. You can lay out the commits ahead of the work (`but commit --empty`, placed with `--above` or `--below`) and bring each change into the commit where it belongs (`but amend <files or hunks> --target <commit>`).

End each commit with two trailers. `<tool> (<model>)` is the tool and model you run as.

- `Generated-by: <tool> (<model>)`
- `Directed-by: @gitUser@`

### Merging

History is written. Once a branch has merged, its commits stay as they are, and later work on that piece goes on a new branch. We merge when we decide to, and I will tell you when.

- Merge with `but merge --no-ff <branch>`. The merge commit shows a reader which commits made up the piece of work.
- Merge a stack from the bottom, one branch at a time, so each branch keeps its own merge commit. `--whole-stack` gives the stack only one.
