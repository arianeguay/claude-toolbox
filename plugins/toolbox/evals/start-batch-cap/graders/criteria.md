---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Counts ABC-4 as 3 points
- Current batch is at most 15 points and at most 10 issues
- Remaining issues printed under a 'next batch' heading with the exact `/toolbox:start-batch <keys>` invocation
- Prints an ordering table with the criterion that produced it
- No worktree, branch or tracker write
