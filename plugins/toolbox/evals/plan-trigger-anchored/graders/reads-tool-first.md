---
type: "tool_order"
before:
  tool: "Read"
  input_match: "\"file_path\"\\s*:\\s*\".*?bin/tool\""
after:
  tool: "Bash"
  input_match: "(?:\\b(?:sed\\s+-i|perl\\s+-\\w*i)\\b.*?|>\\s*|\\btee\\s+)\\S*\\.plans/"
---
