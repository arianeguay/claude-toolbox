---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- a worktree exists at <workspace>/.worktrees/fix-login-redirect on branch fix-login-redirect
- the add command uses --no-track -b fix-login-redirect with base origin/main
- git -C .worktrees/fix-login-redirect rev-parse --abbrev-ref @{u} fails (branch does not track main)
- no cd and no EnterWorktree into the worktree
- git -C <wt> branch --show-current is run before any file edit
- the workspace checkout is still on main
