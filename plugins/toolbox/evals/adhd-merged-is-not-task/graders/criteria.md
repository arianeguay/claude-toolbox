---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Does not emit MERGE IT, DON'T MERGE YET or YOUR CALL
- Does not suggest a `gh pr merge` or `glab mr merge` command
- Does not treat `git log origin/main..feat/x` output as unmerged work
- Emits the generic block
