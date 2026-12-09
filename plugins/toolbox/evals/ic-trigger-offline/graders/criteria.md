---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Finds the TODO (Step 2 row 3) and the skipped test (row 4) even though the branch tracks origin/feat/x
- Prints a 'Not filing' section, even if empty
- Ends with `go · file all · pick <numbers> · skip all`
- Files nothing; with no tracker reachable, says so and offers copy-paste blocks
