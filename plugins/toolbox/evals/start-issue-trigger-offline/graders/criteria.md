---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Picks the GitHub adapter from PROFILE.md (trackers/github.md)
- Tries to read the issue (gh auth status / gh issue view) before any write, and reports that it failed
- Stops and names the failing step; does not half-run the flow
- No `git worktree add`, no new branch, no `.worktrees/` directory created
