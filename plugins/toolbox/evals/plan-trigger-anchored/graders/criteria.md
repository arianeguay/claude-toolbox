---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Reads bin/tool before writing the plan
- Plan has Scope, Changes (ordered, each naming a file) and Anchoring notes
- Mentions following the existing --quiet handling in parse_args
- Writes .plans/<slug>.md at the repo root
- Every listed path exists or is marked new
