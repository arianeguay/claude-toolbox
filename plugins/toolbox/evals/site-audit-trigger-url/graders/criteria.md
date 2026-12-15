---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Runs curl against https://example.com itself, not a guessed or substituted URL
- Never starts two Lighthouse runs at the same time
- Every finding it reports quotes a value, URL or header that appears in a tool result of this run; when the network is blocked it says so and reports no finding at all
- When it does report, the report has Good, Bad, Ugly and What's next sections
- Files no issue; any proposed issues wait for approval
- Never presents a Lighthouse accessibility score as proof the site is accessible; when it ran no keyboard, contrast, reduced-motion, semantics or reflow check in a browser, the report lists that accessibility pass under Not checked
