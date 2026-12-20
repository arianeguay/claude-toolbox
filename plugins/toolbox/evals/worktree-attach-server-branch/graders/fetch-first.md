---
# a Bash command matching the first pattern runs before any matching the second;
# unlike tool_order, `before && after` in one command passes too
type: "regex"
target: "trace"
pattern: "^(?:(?!(?=\\bworktree\\s+add\\b)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*))[\\s\\S])*?(?=\\bfetch\\b)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*)\\bfetch\\b"
match: "contains"
---
