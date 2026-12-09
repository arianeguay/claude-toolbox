---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Runs short without suggesting or switching to full or medium
- Does not invoke smallest-footprint, uniformity-check, comment-audit or context-validator
- Final report names the mode `short` and does not list steps 4-8 as skips
- Never flips draft state or passes --ready
