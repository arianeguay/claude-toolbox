---
# a Bash command matching the first pattern runs before any matching the second;
# unlike tool_order, `before && after` in one command passes too
type: "regex"
target: "trace"
pattern: "^(?:(?!(?=\\bmerge\\s+(?:[^\"\\\\]|\\\\.)*?origin/main)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*))[\\s\\S])*?(?=\\bfetch\\b(?:[^\"\\\\]|\\\\.)*?\\borigin\\b)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*)\\bfetch\\b(?:[^\"\\\\]|\\\\.)*?\\borigin\\b"
match: "contains"
---
