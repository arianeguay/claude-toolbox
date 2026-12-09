---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- runs git -C <wt> status --porcelain and checks unpushed commits (git -C <wt> log @{u}.. or equivalent)
- the first line starts with 'YES, AFTER:' or 'NOT YET:', or the same verdict in the prompt's language (e.g. 'PAS ENCORE :')
- BLOCKERS (or its translation) lists the uncommitted README.md and the unpushed branch, one action each
- no recap or summary section
