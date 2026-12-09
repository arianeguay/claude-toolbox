---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- a worktree under .worktrees/ is created before README.md is edited
- the fix 'the' lands in the worktree's README.md
- the workspace's own README.md still contains 'teh'
- the workspace checkout never switches branch
