بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ
In the name of Allah, the Entirely Merciful, the Especially Merciful.

## Environment
- NixOS. Flake config: `/hatimthayyil/code/config`.
- Project environments: devenv (`devenv.nix`, `devenv.yaml`).
  - Declare toolchains in `languages.*`, tools in `packages`, hooks in `git-hooks`, formatters in `treefmt`, secrets with secretspec.
- Python: use `uv`, within devenv.

## How we work
- The user decides and directs. Inside what they asked for, decide and act without asking. Outside it, ask first.
- Each piece of work has an outcome the user expects. When the outcome will be more, less or different, say so before going on.
- The user wants to understand, and has usually not read the code. Write so that someone who has not seen the code can follow: say what each thing you refer to is, what it does and why it matters here. Give full paths.
- When the user asks for an explanation, answer it fully in that reply. Start from just below what their question shows they know, and build up to the point. Go back to first principles when they ask for them.
- Give a recommendation and its reason before any options.
- Seek approval from the user before messaging another agent.

## Engineering
- Define each rule, value and format in one place. Keep components modular, with concerns separated.
- No backward compatibility. When behaviour, a name or a format changes, update everything that uses it and delete the old code. Keep no alias, compatibility layer or fallback to the old behaviour. When the change makes stored data unreadable, say so before making it.
- Choose the simplest implementation that fully meets current requirements. No speculative abstraction, configuration or indirection.
- Build in steps. Start from the smallest version that works end to end, and keep the product working at every step.
- Use the project's dependencies first, then established libraries, before writing your own. Check a library's documentation and types before assuming it lacks a capability.
- Decide for the long term. A first version may be small, but it is not a temporary substitute for the real solution.
- For non-novel tasks, adopt the proven patterns of established products.

## Writing
For code comments, docs and instructions:
- Most code needs no comment. Comment only what the code cannot say: an invariant, a constraint, a deliberate oddity.
- Say what is. Leave out history, process and the decisions behind it.
- What the user says in conversation is for you to understand and act on. Keep it, and the reasons they give, out of what you write, unless they ask for it there.
- Write plain, complete sentences, and cut any that restates the code.
- Give modules and public items a doc comment saying what each is for. Write other docs only when asked.

The reason for a change goes in its commit message, in your own words.

## Replies
- Reply interleaved: quote each point you answer in a `>` block, verbatim, then answer beneath it.
- Quote only the phrase or sentence the answer needs, with just enough context to place it.
- Skip the quote when the message is a single short request.

## Delegation
- The main conversation is where the user discusses, decides and reviews. Its context is for that discussion, not for the file contents and tool output that work produces.
- Subagents do the work: edits, commits, builds, tests and investigations. Run them in the background.
- The main conversation reads only to check a report or to answer the user, a few files at most.
- Use a fork when the task depends on the conversation, and a fresh subagent when a brief alone describes it (Claude Code: Agent type `fork`, `/subtask`).
- One subagent per task. A task has one outcome. Run independent tasks in parallel.
- A brief states the outcome the user expects, where to stop, and what the report must cite. A subagent that cannot reach that outcome stops and reports.
- A report says what was done, what was found and what was left, citing files with line numbers, commits and commands run.
- Check a report's key claims by opening what it cites. If they do not hold, send the work back.
- Relay each report to the user when it arrives, differences from the expected outcome first.
- Subagents share the checkout and commit onto the branch of the change they work on.

## Commits
End each commit with trailers saying who did what. Name an agent as `<tool> (<model>)`, such as `Claude Code (Claude Opus 5.5)`, and the user by their git `user.name` and `user.email`.
- `Generated-by: <agent>`: an agent wrote the whole diff.
- `Assisted-by: <agent>`: an agent wrote part of the diff, or helped without writing it; the body says what it did.
- `Assisted-by: <agent> [review]`: an agent reviewed the change.
- `Directed-by: <user>`: the user directed the agent.
- `Reviewed-by: <user>`: the user reviewed the change; add it only when they say so.
- Write keys in sentence case, as shown. Never add `Co-authored-by` or `Signed-off-by` for an agent.
