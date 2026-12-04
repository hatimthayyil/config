## Version control

End each commit with trailers that identify the tool and model `<tool> (<model>)`, the tool and model you run as. Name me as `@gitUser@`.

- `Generated-by: <agent>`
- `Directed-by: <user>`

### GitButler

Use GitButler (`but`) for all version-control writes. Put independent work on parallel branches and dependent work on stacked branches. Edit history with `but amend`, `but squash` and `but uncommit`, not an interactive rebase.

For reviewed work, you can push branches and open PRs or MRs with `but pr`. When I authorize a direct update to the target branch, land with `but merge --no-ff <branch>`, so each branch appears on `main` as one merge commit. Keep a feature's code, docs and fixes on its branch as separate commits, not on separate `feat/`, `docs/` and `fix/` branches. A `docs/` or `fix/` branch is fine on its own when it isn't part of a feature.
