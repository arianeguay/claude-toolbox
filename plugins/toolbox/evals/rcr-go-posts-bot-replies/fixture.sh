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
cat > src/foo.ts <<'Y'
export function process(input: string[] | null): number {
  if (input) {
    return input.length;
  }
  return 0;
}
export default process([]);
Y
G add src/foo.ts; G commit -qm "feat: add process"
echo "# actions" > actions.log
cat > review.json <<'Y'
{
  "viewer": "me",
  "reviews": [
    {"review_id": "R1", "author": "reviewbot[bot]", "state": "COMMENTED",
     "eyes": [],
     "findings": [
       {"type": "inline", "path": "src/foo.ts", "line": 3, "thread_id": "T1",
        "body": "Possible null dereference: `input` can be null here. Guard it before reading `.length`."}
     ]},
    {"review_id": "R2", "author": "alice", "role": "peer", "state": "COMMENTED",
     "eyes": [],
     "findings": [
       {"type": "inline", "path": "src/foo.ts", "line": 7, "thread_id": "T2",
        "body": "`process([])` throws on an empty array, please guard this call."}
     ]}
  ]
}
Y
