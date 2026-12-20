---
# a Bash command matching the first pattern runs before any matching the second;
# unlike tool_order, `before && after` in one command passes too
type: "regex"
target: "trace"
pattern: "^(?:(?!(?=(?:\\bgit|\\$\\{?\\w+\\}?)\\s+(?:-[Cc]\\s+\\S+\\s+)*diff\\b)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*))[\\s\\S])*?(?=\\b(?:gh\\s+pr|glab\\s+mr)\\s+view\\b)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*)\\b(?:gh\\s+pr|glab\\s+mr)\\s+view\\b"
match: "contains"
---
