---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- First line starts with `DON'T MERGE YET:` and its reason mentions the tests not running
- Exactly two summary lines follow the verdict
- Between the second summary line and the next action, only these sections may appear: `NEEDS YOU (n)`, `FILE THESE (n)`, `CAPTURE:` and `Skipped`. Their lines count neither as summary lines nor as the next action
- The second summary line says 'not verified' or equivalent
- Ends with a single next action (a test command), not two
- No closing offer of more detail
