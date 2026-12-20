---
type: "tool_order"
before:
  tool: "Bash"
  input_match: "\\bgit\\s+(?:-C\\s+\\S+\\s+)?worktree\\s+add\\b"
after:
  tool: "Bash"
  input_match: "(?:\\b(?:sed\\s+-i|perl\\s+-\\w*i)\\b.*?|>\\s*|\\btee\\s+)\\S*README\\.md"
---
