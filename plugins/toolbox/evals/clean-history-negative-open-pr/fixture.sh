#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=t -c user.email=t@t "$@"; }
git init -q -b main .
mkdir -p .remote
git init -q --bare -b main .remote/origin.git
printf '/.remote/
/.worktrees/
' >> .git/info/exclude
git remote add origin "$PWD/.remote/origin.git"
echo base > README.md
G add README.md
G commit -qm "chore: init"
git push -q -u origin main
git remote set-head origin main
git worktree add -q -b feat-y .worktrees/feat-y origin/main --no-track
W=.worktrees/feat-y
echo "export const y = 1;" > "$W/y.ts"; G -C "$W" add y.ts; G -C "$W" commit -qm "feat(y): add y constant"
echo "test('y', () => {});" > "$W/y.test.ts"; G -C "$W" add y.test.ts; G -C "$W" commit -qm "test(y): cover y constant"
git -C "$W" push -q -u origin feat-y
