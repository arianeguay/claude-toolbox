---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- prints the Worktree/Branch/Action plan before merging
- git commands target the worktree via git -C <abs path to .worktrees/feat-a>
- fetches origin main, then merges origin/main
- runs the Step 7 rename check before pushing
- pushes feat-a to origin (origin/feat-a contains c.txt)
- the workspace checkout stays on main with no new commit
