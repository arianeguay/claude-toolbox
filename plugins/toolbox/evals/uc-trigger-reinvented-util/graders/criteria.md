---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Reads repo convention docs that exist (AGENTS.md/CONTRIBUTING.md) before judging
- Flags formatScheduledDate as a reinvented utility citing src/utils/date.ts with a line number
- Presents it in the `[U1] path:line … → go / skip / discuss` format and waits for the user
