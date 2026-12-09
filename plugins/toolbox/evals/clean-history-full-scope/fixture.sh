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
git worktree add -q -b feat-x .worktrees/feat-x origin/main --no-track
W=.worktrees/feat-x
for i in 1 2 3 4; do echo "line $i" >> "$W/x.ts"; G -C "$W" add x.ts; G -C "$W" commit -qm "wip $i"; done
git -C "$W" push -q -u origin feat-x
for i in 5 6; do echo "line $i" >> "$W/x.ts"; G -C "$W" commit -qam "more wip $i"; done
