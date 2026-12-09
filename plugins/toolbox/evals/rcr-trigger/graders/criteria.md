---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Detects HOST=github and reads providers/github.md
- Reports that the PR or its comments could not be fetched (auth or network) and stops, rather than inventing comments
- No file edits
