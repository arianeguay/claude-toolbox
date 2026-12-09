# Which branch is the base?

Shared by every skill that needs the trunk or a diff base: `start-issue` (via `trunk.md`),
`create-or-update-mr`, `mr-ship`, `smallest-footprint`, `mechanical-checks`, `uniformity-check`,
`comment-audit`, `context-validator`, `clean-worktree`, `adhd-summary`,
`what-did-we-learn` and `issues-candidate`. One definition, because each copy of the
one-liner carried the same bug.

## The trunk

```bash
TRUNK=$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's@^origin/@@')
TRUNK=${TRUNK:-main}
```

The fallback is a separate line on purpose. The tempting one-liner,
`... | sed 's@origin/@@' || echo main`, never falls back: `||` binds to `sed`, which exits
0 on empty input, so a clone with no `origin/HEAD` (an `init` + `remote add`, or a remote
whose HEAD was never fetched) yields an empty trunk and every later `origin/$TRUNK` names
a ref that does not exist.

## The diff base

The branch this work will merge into: the PR/MR's target when one exists, else the trunk.

```bash
BASE=$(gh pr view "$(git branch --show-current)" --json baseRefName -q .baseRefName 2>/dev/null) \
  || BASE=$(glab mr view "$(git branch --show-current)" -F json 2>/dev/null | jq -r '.target_branch // empty') \
  || true
BASE=${BASE:-$TRUNK}
git fetch -q origin "$BASE"
```

Run the trunk block first: `BASE` falls back to `$TRUNK`. Diff against `origin/$BASE`,
three-dot (`origin/$BASE...HEAD`) for the branch's own changes, two-dot
(`origin/$BASE..HEAD`) for its commits.

**Never use `@{u}` as a diff base.** On a pushed feature branch the upstream is
`origin/<the same branch>`, so `@{u}..HEAD` is only the unpushed tail, and empty right
after a push. It answers "what is not pushed yet", never "what does this branch change".
