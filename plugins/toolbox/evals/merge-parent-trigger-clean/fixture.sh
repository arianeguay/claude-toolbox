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
git worktree add -q -b feat-a .worktrees/feat-a origin/main --no-track
echo b > .worktrees/feat-a/b.txt
G -C .worktrees/feat-a add b.txt
G -C .worktrees/feat-a commit -qm "feat: add b"
git -C .worktrees/feat-a push -q -u origin feat-a
T=$(mktemp -d)
git clone -q .remote/origin.git "$T/c"
echo c > "$T/c/c.txt"; G -C "$T/c" add c.txt; G -C "$T/c" commit -qm "feat: add c"
git -C "$T/c" push -q origin main
rm -rf "$T"
