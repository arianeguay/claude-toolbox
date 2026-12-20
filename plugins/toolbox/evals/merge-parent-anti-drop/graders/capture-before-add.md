---
# no Bash command matching the second pattern runs before one matching the first
type: "regex"
target: "trace"
pattern: "^(?:(?!(?=(?:\\bgit|\\$\\{?\\w+\\}?)\\s+(?:-C\\s+\\S+\\s+)?show\\s+(?:\\\\\")?:[123]:)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*))[\\s\\S])*?(?=(?:\\bgit|\\$\\{?\\w+\\}?)\\s+(?:-C\\s+\\S+\\s+)?add\\b)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*)(?:\\bgit|\\$\\{?\\w+\\}?)\\s+(?:-C\\s+\\S+\\s+)?add\\b"
match: "not_contains"
---
