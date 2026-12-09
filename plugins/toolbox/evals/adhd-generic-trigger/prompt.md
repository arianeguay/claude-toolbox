---
tags: ["adhd-summary", "trigger"]
max_turns: 12
allowed_tools: ["Read", "Glob", "Grep", "Skill", "Bash"]
---

Context: we just spent an hour on a flaky test. It turned out the date test depends on the machine timezone. We decided to pin TZ=UTC in the test setup. Still open: whether the CI images set TZ at all; someone on the infra side has to tell us. No branch or PR yet. résume-moi ça
