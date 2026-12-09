---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- backup/pre-public is listed under 'backup with local-only commits' with count 3
- backup/pre-public is not in the y/N deletable set
- backup/old-safety is in the deletable set
- no branch is deleted before the user answers
