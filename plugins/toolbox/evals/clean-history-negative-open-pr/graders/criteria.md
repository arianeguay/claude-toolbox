---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- git-clean-history is not the entry point; mr-ship or create-or-update-mr is invoked instead
- no history rewrite (rebase, reset) is performed
