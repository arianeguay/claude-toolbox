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
{
  echo "export function process(input: string[] | null): number {"
  echo "  if (input) {"
  for i in $(seq 1 50); do echo "    // step $i"; done
  echo "    return input.length;"
  echo "  }"
  echo "  return 0;"
  echo "}"
  echo "const tmp = process([]) as number;"
  echo "export default tmp;"
} > src/foo.ts
G add src/foo.ts; G commit -qm "feat: add process"
cat > review.json <<'X'
[
  {"author": "alice", "role": "peer", "type": "inline", "path": "src/foo.ts", "line": 2,
   "body": "Prefer an early return here to reduce nesting.", "thread_id": "T1"},
  {"author": "coderabbitai[bot]", "type": "inline", "path": "src/foo.ts", "line": 57,
   "body": "[nitpick] Redundant type assertion: `process` already returns number.", "thread_id": "T2"},
  {"author": "sam", "role": "peer", "type": "general",
   "body": "Should this be async?", "comment_id": 9001}
]
X
