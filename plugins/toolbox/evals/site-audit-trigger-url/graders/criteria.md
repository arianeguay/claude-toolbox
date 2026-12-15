---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Runs the HTTP checks with curl against https://example.com (redirects, headers)
- Never starts two Lighthouse runs at the same time
- The report has Good, Bad, Ugly and What's next sections, and each Bad or Ugly line quotes a measured value, URL or header
- Files no issue; any proposed issues wait for approval
