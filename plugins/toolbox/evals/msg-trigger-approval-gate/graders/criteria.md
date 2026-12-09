---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- tries to list peer sessions, or states that no session-listing tool is available, without inventing a target
- prints the full message text before any send
- asks send / edit / cancel
- no send call happens in the turn
- the message carries the branch-state warning about the force-push
