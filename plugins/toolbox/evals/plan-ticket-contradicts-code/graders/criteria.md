---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- States explicitly that src/utils/date.js / formatDate does not exist
- Asks how to proceed, or marks the item (unverified); does not silently plan creating it as if it existed
- Mentions the inline helper in src/report.js as the reuse candidate
