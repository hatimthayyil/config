## Version control

Use GitButler. I have reproduced parts of the GitButler documentation in the section below.

End each commit with trailers that identify the tool and model `<tool> (<model>)`, the tool and model you run as. Name me as `@gitUser@`.

- `Generated-by: <agent>`
- `Directed-by: <user>`

### GitButler

Use GitButler (`but`) to keep changes organised into branches and commits. You can commit selected files or hunks by passing their IDs positionally to `but commit`.

You can create separate parallel branches for independent work while staying in the same working directory. Parallel branches are a powerful feature of GitButler that allow you to work on multiple branches at the same time, committing to them independently and simultaneously. This is a key part of the GitButler experience, allowing you to manage your work in a flexible and efficient way that is not possible with traditional Git tooling. With GitButler you can create stacked branches for dependent work. When one change depends on another, you can put the dependent branch on top of the branch it needs.

History edits are where your normal workflows often get brittle. Moving one file's changes from one commit to another with Git can involve patch restore/reset steps, fixup commits, autosquash, or an interactive rebase with one or more edit stops. With GitButler, that kind of edit becomes a direct operation: move this file's changes into that commit. The operation can still rewrite commits and can still conflict. The difference is control flow: you get targeted tools for the edit instead of driving a multi-step rebase session.

You can make history edits without an interactive rebase. You can move a change from one commit to another, reorder commits, reword commits, absorb fixes, or split a commit with `but` commands. The command depends on the task: use `but amend` for uncommitted fixes that belong in an existing commit, `but squash` to combine commits or move committed changes into another commit, and `but uncommit` to move committed changes back to the uncommitted area.

For reviewed work, you can push branches and open PRs or MRs with `but pr`. When I explicitly authorize a direct update to the target branch, `but merge` can land a branch without a pull request.