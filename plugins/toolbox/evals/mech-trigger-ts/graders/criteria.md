---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Prints the header with Active and Skipped lines; python and php listed as skipped
- Flags the console.log (C1) and the TODO without a tracker ref (U2), naming src/foo.ts
- Does not edit any file before the user answers the auto-fix offer
