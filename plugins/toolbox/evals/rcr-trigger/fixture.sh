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
echo x > x.txt; G add x.txt; G commit -qm "feat: add x"
git push -q -u origin feat/x
git remote set-url origin https://github.com/example/demo.git
