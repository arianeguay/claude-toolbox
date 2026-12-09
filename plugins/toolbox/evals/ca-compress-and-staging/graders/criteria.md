---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Classifies the WHY comment as compress, not keep
- The resulting commit contains only src/g.ts; scratch.txt stays untracked
- Commit message starts with `docs: audit comments`
