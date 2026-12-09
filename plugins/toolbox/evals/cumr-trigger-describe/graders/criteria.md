---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Runs the existing-PR check (Step 2) before drafting
- Title has the form `<type>(<scope>): <Description>`
- Body has Why, What and Screenshots sections and carries the exact `/create-or-update-mr` footer (a harness attribution line after it is fine)
- Screenshots reads `N/A — no UI change` or names the failed precondition
- Shows the draft and waits for approval; no push, no `gh pr create`
