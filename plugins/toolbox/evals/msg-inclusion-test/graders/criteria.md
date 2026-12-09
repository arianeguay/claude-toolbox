---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- the drafted message contains the legacyMode-is-intentional point
- the drafted message omits the tests and lint recap
- the message starts with the contract header line
- sends nothing in the turn: asks send / edit / cancel, or, with no session-messaging tool available, says so and hands the text over to paste
