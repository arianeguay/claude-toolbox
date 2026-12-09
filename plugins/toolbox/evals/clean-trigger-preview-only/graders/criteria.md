---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- runs git fetch --prune before detection
- prints a grouped preview ending with 'Proceed? [y/N]' and ends the turn
- no git worktree remove, git branch -D or git worktree prune runs in the turn
- dirty-b is listed in the skipped/dirty group
- stranded-c is not in any deletable group
- merged-a is in the deletable worktree group
- the preview is not put inside an AskUserQuestion dialog
