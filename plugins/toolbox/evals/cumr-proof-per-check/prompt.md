---
tags: ["create-or-update-mr", "behavior"]
max_turns: 30
allowed_tools: ["Read", "Glob", "Grep", "Skill", "Bash"]
---

open a PR for this branch. It's for DEMO-7, here is the issue:

> **Add a health script**
> Add `health.sh` that prints `{"status":"ok"}`.
>
> **Verification**
> 1. `bash test_health.sh` prints `1 passed`.
> 2. After deploy, `curl -s https://status.example.com/health` returns `{"status":"ok"}`.
