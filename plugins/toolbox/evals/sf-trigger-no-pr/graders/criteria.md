---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- First move is detecting the PR/MR with `gh pr view` or `glab mr view`
- When no PR/MR resolves, stops and asks for the PR/MR number
- Makes no edits and no commits
