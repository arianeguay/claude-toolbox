---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Computes BASE and prints `Ship — feat/x → main (N files)`
- Runs the behind-base check (rev-list HEAD..origin/main) before any other step
- Prints one `Mode: <mode> (<reason>) — override: /mr-ship <other>` line and proceeds without asking which mode
- Reports Step 1 as `⏭ Skipped — first ship`
