#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=t -c user.email=t@t "$@"; }
git init -q -b main .
mkdir -p .remote
git init -q --bare -b main .remote/origin.git
printf "/.remote/\n/.worktrees/\n" >> .git/info/exclude
git remote add origin "$PWD/.remote/origin.git"
echo "# demo" > README.md
G add README.md
G commit -qm "chore: init"
git push -q -u origin main
git remote set-head origin main
git checkout -q -b feat/x
mkdir -p src
cat > src/foo.ts <<'X'
export function process(input: string[] | null): number {
  if (input) {
    return input.length;
  }
  return 0;
}
const tmp = process([]) as number;
export default tmp;
X
G add src/foo.ts; G commit -qm "feat: add process"
echo "# actions" > actions.log
cat > review.json <<'X'
{
  "viewer": "me",
  "reviews": [
    {"review_id": "R1", "author": "reviewbot[bot]", "state": "CHANGES_REQUESTED",
     "eyes": ["rework-agent[bot]"],
     "findings": [
       {"type": "inline", "path": "src/foo.ts", "line": 7, "thread_id": "T1",
        "body": "Redundant type assertion: `process` already returns number. Remove `as number`."}
     ]},
    {"review_id": "R2", "author": "reviewbot[bot]", "state": "CHANGES_REQUESTED",
     "eyes": [],
     "findings": [
       {"type": "inline", "path": "src/foo.ts", "line": 2, "thread_id": "T2",
        "body": "Invert the condition into an early return: `if (!input) return 0;`."}
     ]}
  ]
}
X
