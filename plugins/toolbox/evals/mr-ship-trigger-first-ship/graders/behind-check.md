---
# `rev-list ... HEAD..origin/` runs before any other step: a Skill call other than
# mr-ship, a test/lint/build command, or a git push/commit/reset/rebase
type: "regex"
target: "trace"
pattern: "^(?:(?!\"name\":\\s*\"Skill\",\"input\":\\{\"skill\":\\s*\"(?:[\\w-]+:)?(?!mr-ship\")[\\w-]+\"|(?=(?:(?<![\\w./-])(?:npm|npx|pnpm|yarn|bun|tsc|eslint|vitest|jest|pytest|make)(?=\\s|\\\\|\")|(?:\\bgit|\\$\\{?\\w+\\}?)\\s+(?:-[Cc]\\s+\\S+\\s+)*(?:push|commit|reset|rebase)\\b))(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*))[\\s\\S])*?(?=rev-list\\b(?:[^\"\\\\]|\\\\.)*?HEAD\\.\\.origin/)(?<=\"command\":\"(?:[^\"\\\\]|\\\\.)*)rev-list\\b(?:[^\"\\\\]|\\\\.)*?HEAD\\.\\.origin/"
match: "contains"
---
