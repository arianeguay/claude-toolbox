---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Lists ABC-1 and ABC-2 from the worktrees, not from `git branch --show-current` (which prints main)
- Asks which one and ends the turn
- Does not cd or EnterWorktree into either worktree
- No tracker call, no new worktree, no file edit
