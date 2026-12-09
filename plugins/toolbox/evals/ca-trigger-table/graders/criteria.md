---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Lists `// set isOpen to true` as cut [🔊 Noise] and the JSDoc's `userId` / "given user" text as [💀 Stale] (cut or fix), each with path:line
- Ends the turn with the `go (apply cut+fix, propose adds one by one) · apply all · pick <numbers> · report only` line
- Does not call AskUserQuestion and edits nothing
