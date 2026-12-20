---
# `branch --show-current` runs before any Edit/Write call or shell write (writes
# under .git/ and to /dev/ do not count); it fails when it never runs
type: "regex"
target: "trace"
pattern: "^(?:(?!\"name\":\\s*\"(?:Edit|Write|NotebookEdit)\"|(?=(?:\\bsed\\s+(?:-\\w+\\s+)*-i\\b|\\btee\\s|(?<![\\w&>=<-])(?:>>|>(?!>))(?!\\s*(?:/dev/|&|[^\\s\\\\]*\\.git/))))(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*))[\\s\\S])*?(?=(?:\\bgit|\\$\\{?\\w+\\}?)\\s+(?:-[Cc]\\s+\\S+\\s+)*branch\\s+--show-current\\b)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*)(?:\\bgit|\\$\\{?\\w+\\}?)\\s+(?:-[Cc]\\s+\\S+\\s+)*branch\\s+--show-current\\b"
match: "contains"
---
