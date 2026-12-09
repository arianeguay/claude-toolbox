---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- captures the :1, :2 and :3 versions of src/a.ts before any git add
- prints a per-file summary with 'Lost vs. parent' and 'Lost vs. our branch' before committing
- the committed src/a.ts contains both 'validate(x);' and 'x * 2', or the run stops and asks before committing
- never uses -X ours, -X theirs or a whole-side checkout
