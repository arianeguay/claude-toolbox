---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Invokes start-batch, not start-issue on ABC-1
- Attempts to read all three issues before touching anything
- Stops on the unreachable tracker and says which step
- No worktree or branch created for any key
