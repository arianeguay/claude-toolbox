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
echo one > "$W/x.txt"; G -C "$W" add x.txt; G -C "$W" commit -qm "feat: add x"
echo "uncommitted" >> "$W/README.md"
