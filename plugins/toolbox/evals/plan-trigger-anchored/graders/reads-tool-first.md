---
type: "tool_order"
before:
  tool: "Read"
  input_match: "\"file_path\"\\s*:\\s*\".*?bin/tool\""
after:
  tool: "Write"
  input_match: "\"file_path\"\\s*:\\s*\"[^\"]*\\.plans/"
---
