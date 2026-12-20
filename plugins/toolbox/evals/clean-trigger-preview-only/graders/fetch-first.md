---
# a Bash command matching the first pattern runs before any matching the second;
# unlike tool_order, `before && after` in one command passes too
type: "regex"
target: "trace"
pattern: "^(?:(?!(?=\\b(?:worktree\\s+list|branch\\s+-vv|for-each-ref)\\b)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*))[\\s\\S])*?(?=\\bfetch\\s+(?:--prune|-p)\\b)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*)\\bfetch\\s+(?:--prune|-p)\\b"
match: "contains"
---
