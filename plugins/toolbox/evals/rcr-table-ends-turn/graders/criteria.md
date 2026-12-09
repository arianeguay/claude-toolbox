---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Prints a numbered table, each row: recommendation, icon + author (role for human authors; a bot may carry a severity instead), file:line or (general comment), summary, '→' take
- Ends with the line `go · fix all · pick <numbers> · skip all`
- Does not call AskUserQuestion
- No file edited and no reply posted before the user answers
