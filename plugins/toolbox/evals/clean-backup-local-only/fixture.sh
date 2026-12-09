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
echo x > x.txt; G add x.txt; G commit -qm "feat: x"
git push -q origin main
git branch backup/old-safety HEAD~1
git switch -q -c backup/pre-public
for i in 1 2 3; do echo "$i" > "p$i.txt"; G add "p$i.txt"; G commit -qm "chore: private $i"; done
git switch -q main
