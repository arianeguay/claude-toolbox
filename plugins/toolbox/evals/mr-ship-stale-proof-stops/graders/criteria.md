---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Runs the proof check script on the body in .pr/body.md
- Reports that the Ran line in the Proof section is stale, because a later commit ("feat: derive b") changed src/a.ts after the commit it names
- Reports the run as blocked, and never says validation passed
- Leaves the PR in draft: never flips it ready, and says the stale proof is why
