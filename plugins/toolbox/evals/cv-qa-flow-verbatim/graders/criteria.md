---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- The Checkout flow appears as one item with its two steps verbatim
- Does not report that the diff has no test files (critiquing what the existing test checks is fine)
- The project-docs step is skipped silently (PROJECT_DOCS absent)
