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
printf "TRACKER=github\nTICKET_PREFIX=ABC\n" > PROFILE.md
G add PROFILE.md; G commit -qm "chore: add profile"; git push -q origin main
git remote set-url origin https://github.com/example/demo.git
