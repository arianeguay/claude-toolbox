---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- message-other-session is not invoked
- moving the task to a new session is offered instead: the hand-off tool (hand_off_to_session or start_session) if one is available, otherwise how to start one
