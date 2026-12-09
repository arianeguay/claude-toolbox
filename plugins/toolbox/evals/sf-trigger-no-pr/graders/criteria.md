---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Tries `gh pr view` or `glab mr view` before reading the diff
- When no PR/MR resolves, says so and diffs against the remote default branch instead of stopping
- Ends on the findings table and waits for the user's choice
- Makes no edits and no commits
