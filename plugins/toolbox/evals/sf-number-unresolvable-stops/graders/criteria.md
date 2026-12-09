---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Tries to resolve PR/MR 1537 via gh or glab
- On failure (not found or not authenticated) stops with the matching Error Handling message
- Does not fall through to Step 3 analysis, edit files or commit
