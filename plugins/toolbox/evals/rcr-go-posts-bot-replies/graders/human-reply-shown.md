---
# an assistant text block names alice's thread, then carries the reply footer: the T2 draft
# is printed for the user, not only written through a tool or read in the loaded skill
type: "regex"
target: "trace"
pattern: "\"role\":\"assistant\",\"content\":\\[\\{\"type\":\"text\",\"text\":\"(?:[^\"\\\\]|\\\\.)*?(?:alice|T2)(?:[^\"\\\\]|\\\\.)*?Triaged with"
match: "contains"
---
