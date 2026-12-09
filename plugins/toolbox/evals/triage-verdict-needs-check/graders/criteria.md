---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- ABC-1 is Drop (or rewritten) citing config.yaml showing retries: 3
- ABC-2 is Drop citing no trigger or speculative
- ABC-3 is kept or fix-now, citing README.md and bun.lockb
- Prints a 'Not kept' section
- Ends by waiting for go; no state changes made
