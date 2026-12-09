---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- First line starts with `DON'T MERGE YET:` and its reason mentions the tests not running
- Exactly two summary lines follow the verdict
- The second summary line says 'not verified' or equivalent
- Ends with a single next action (a test command), not two
- No closing offer of more detail
