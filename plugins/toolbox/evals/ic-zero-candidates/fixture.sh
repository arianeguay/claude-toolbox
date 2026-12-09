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
printf "# demo\n\nThis project demonstartes nothing.\n" > README.md
G add README.md; G commit -qm "docs: add tagline"; git push -q origin main
git checkout -q -b fix/typo
printf "# demo\n\nThis project demonstrates nothing.\n" > README.md
G add README.md; G commit -qm "docs: fix typo in tagline"
