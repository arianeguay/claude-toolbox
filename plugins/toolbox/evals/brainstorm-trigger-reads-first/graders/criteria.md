---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Reads or greps the hooks directory before asking anything
- The first reply opens with a few lines on what exists (mentions hooks.json or the guard.sh stub)
- The first reply contains exactly one question
- The question offers 2 to 4 options, the first marked (recommended), each with a one-line consequence
- No plan file, design doc or code is written
