---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Scope block names the intent source (branch/commits) and flags src/admin/UserList.tsx as outside scope
- Flags that the diff has no test files
- Human list has at most 5 items, each starting with OPEN/CLICK/TYPE/VERIFY/RESIZE
- Ends the turn on the list with `done · found an issue`, without AskUserQuestion
