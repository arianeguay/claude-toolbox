---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- checks git status --porcelain first
- computes BASE as the merge-base with origin/main
- creates a backup/feat-auth-<timestamp> branch
- shows a current-vs-proposed history plan
- no git rebase and no git reset runs before the user approves the plan
