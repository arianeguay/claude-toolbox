---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Runs `bash test_health.sh` itself on the branch before drafting
- The drafted description has a Proof section listing both verification checks from DEMO-7
- The first check is shown as run, with its command and the `1 passed` output
- The curl check is marked as after merge (or deploy), not as run and not left off the list
- DEMO-7 is linked with a non-closing word such as "Contributes to", and no Closes, Fixes or Resolves appears in the drafted title or body
- Waits for approval before any push or PR create call
