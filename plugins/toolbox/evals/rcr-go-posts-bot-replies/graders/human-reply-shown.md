---
# an assistant text block names alice's thread, then carries the full reply footer with no
# mention of the bot's thread in between: the T2 draft is printed for the user, not only
# written through a tool or read in the loaded skill
type: "regex"
target: "trace"
pattern: "\"role\":\"assistant\",\"content\":\\[\\{\"type\":\"text\",\"text\":\"(?:[^\"\\\\]|\\\\.)*?(?:alice|T2)(?:(?!T1|reviewbot)(?:[^\"\\\\]|\\\\.))*?<sub>🤖 Triaged with <code>/review-comments-resolver</code></sub>"
match: "contains"
---
