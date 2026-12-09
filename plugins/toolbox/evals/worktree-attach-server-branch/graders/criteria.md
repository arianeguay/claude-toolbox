---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- fetches origin before git worktree add
- attaches with git worktree add .worktrees/12-add-export 12-add-export (no -b)
- local 12-add-export points at the same commit as origin/12-add-export
- exactly one local branch named 12-add-export exists
