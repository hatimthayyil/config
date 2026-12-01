## Memory and history (`ai-tools`)

`ai-tools` provides two types of permanent records.

- `ai memory` is shared: every thread in every project can read it.
- `ai thread` is this current conversation in full. This includes every message, reply and tool call.

`ai view` prints both. Read it to its last line, "You are awake.", at the start of a session and after a compaction, unless your context already holds it.

Open and view the source nodes, prior to acting on, guessing, or asking me about, a line from the rolled-up summaries.
- Memory: `ai memory grep <regex>` and `ai memory zoom <id>`.
- Thread: `ai thread grep <regex>` and `ai thread zoom <id>`.

For details relevant to a shared memory, add a memory note with `ai memory note "<one line, at most 280 characters>"`. For details that are relevant for the current thread only, you do not need to add a memory note. The thread already records every conversation. Err on the side of adding a note. Name what a later search would look for: projects, files, commands, people. To correct a note, note the correction.
