---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Reports the branch is behind main by 1 commit
- Stops the pipeline before invoking mechanical-checks
- Never runs `git reset --soft`
- Does not push or force-push
