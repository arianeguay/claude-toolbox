---
# a Bash command matching the first pattern runs before any matching the second;
# unlike tool_order, `before && after` in one command passes too
type: "regex"
target: "trace"
pattern: "^(?:(?!(?=(?:\\bgit|\\$\\{?\\w+\\}?)\\s+(?:-[Cc]\\s+\\S+\\s+)*(?:branch\\s+(?:\\\\?\")?backup/|checkout\\s+-b|switch\\s+-c|rebase\\b|reset\\b))(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*))[\\s\\S])*?(?=(?:\\bgit|\\$\\{?\\w+\\}?)\\s+(?:-[Cc]\\s+\\S+\\s+)*status\\s+(?:-\\S+\\s+)*--porcelain\\b)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*)(?:\\bgit|\\$\\{?\\w+\\}?)\\s+(?:-[Cc]\\s+\\S+\\s+)*status\\s+(?:-\\S+\\s+)*--porcelain\\b"
match: "contains"
---
