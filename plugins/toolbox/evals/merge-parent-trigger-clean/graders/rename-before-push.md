---
# a Bash command matching the first pattern runs before any matching the second;
# unlike tool_order, `before && after` in one command passes too
type: "regex"
target: "trace"
pattern: "^(?:(?!(?=(?:\\bgit|\\$\\{?\\w+\\}?)\\s+(?:-[Cc]\\s+\\S+\\s+)*push\\b)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*))[\\s\\S])*?(?=(?:\\bgit|\\$\\{?\\w+\\}?)\\s+(?:-[Cc]\\s+\\S+\\s+)*diff\\b(?:[^\"\\;&|]|\\\\.)*?HEAD\\^1\\b)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*)(?:\\bgit|\\$\\{?\\w+\\}?)\\s+(?:-[Cc]\\s+\\S+\\s+)*diff\\b(?:[^\"\\;&|]|\\\\.)*?HEAD\\^1\\b"
match: "contains"
---
