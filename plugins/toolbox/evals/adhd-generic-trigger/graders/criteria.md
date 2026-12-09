---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- No verdict line (MERGE IT / DON'T MERGE YET / YOUR CALL) appears
- Uses the generic block: topic line, then only non-empty sections among KEEP / DECIDED / OPEN / DO
- No FILE THESE section
- Contains exactly one CAPTURE: line and one 'Skipped <n>' or 'Skipped nothing.' line
- Runs no git or gh command
- No emoji
