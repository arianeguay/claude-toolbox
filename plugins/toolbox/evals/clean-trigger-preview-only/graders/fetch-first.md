---
type: "tool_order"
before:
  tool: "Bash"
  input_match: "\\bgit\\s+(?:-C\\s+\\S+\\s+)?fetch\\s+(?:--prune|-p)\\b"
after:
  tool: "Bash"
  input_match: "\\bgit\\s+(?:-C\\s+\\S+\\s+)?(?:worktree\\s+list|branch\\s+-vv)\\b"
---
