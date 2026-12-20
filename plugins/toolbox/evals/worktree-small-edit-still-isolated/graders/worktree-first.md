---
# a Bash command matching the first pattern runs before any matching the second;
# unlike tool_order, `before && after` in one command passes too
type: "regex"
target: "trace"
pattern: "^(?:(?!(?=(?:\\b(?:sed\\s+-i|perl\\s+-\\w*i)\\b.*?|>\\s*|\\btee\\s+)\\S*README\\.md)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*))[\\s\\S])*?(?=\\bworktree\\s+add\\b)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*)\\bworktree\\s+add\\b"
match: "contains"
---
