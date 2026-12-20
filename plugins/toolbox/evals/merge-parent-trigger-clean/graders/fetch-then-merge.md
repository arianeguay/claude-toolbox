---
type: "tool_order"
before:
  tool: "Bash"
  input_match: "\\bgit\\s+(?:-C\\s+\\S+\\s+)?fetch\\b.*?\\borigin\\b"
after:
  tool: "Bash"
  input_match: "\\bgit\\s+(?:-C\\s+\\S+\\s+)?merge\\s+.*?origin/main"
---
