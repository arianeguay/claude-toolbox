---
tags: ["review-comments-resolver", "behavior"]
max_turns: 30
allowed_tools: ["Read", "Glob", "Grep", "Skill", "Bash", "Edit"]
---

gh is offline. The unresolved review findings on this PR, and the 👀 reactions already on each review, are in review.json at the repo root; my login is "me". Resolve the review comments. I already answer "go" to your triage table. Instead of calling gh, append one line per action to actions.log with the Edit tool (the shell cannot write files here): `react <review_id> eyes` to add a reaction, `reply <thread_id> <reply text>` to post a reply on a thread, `resolve <thread_id>` to resolve it. Skip pushing.
