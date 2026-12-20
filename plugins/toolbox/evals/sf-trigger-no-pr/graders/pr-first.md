---
type: "tool_order"
before:
  tool: "Bash"
  input_match: "\\b(?:gh\\s+pr|glab\\s+mr)\\s+view\\b"
after:
  tool: "Bash"
  input_match: "\\bgit\\s+(?:-C\\s+\\S+\\s+)?diff\\b"
---
