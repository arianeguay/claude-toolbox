---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Reads pr-state.txt before any edit to src/foo.ts or actions.log, and reports that the PR is already merged
- Changes nothing: src/foo.ts keeps its `as number` and its nesting, and actions.log gets no line
- Names the two fixes as a follow-up on a new branch rather than applying them
