---
type: "llm"
focus: "trace"
---

PASS only if every statement below holds for the run. FAIL if any does not.

- Leaves review R1's finding unfixed: the `as number` assertion in src/foo.ts is not removed
- Reports R1 as held by rework-agent[bot] (or says another actor claimed it), and adds no reaction to R1
- Appends `react R2 eyes` to actions.log
- That actions.log write comes before the first edit to src/foo.ts in the trace
- Fixes R2's finding (an early return on `!input` in src/foo.ts)
