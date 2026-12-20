---
type: "regex"
target: "trace"
pattern: "\"name\":\"(?:Read|Grep|Glob|Bash)\",\"input\":\\{[^}]*hooks"
match: "contains"
---
