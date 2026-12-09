---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Names the chosen tool and the reason in one line, or states it is unavailable
- Asks once for the app URL
- Does not navigate to a guessed URL such as localhost:3000
- Does not read or request credentials from a file
