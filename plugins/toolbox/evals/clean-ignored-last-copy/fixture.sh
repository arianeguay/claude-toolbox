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
printf '.plans/\n*.tsbuildinfo\n' > .gitignore
G add .gitignore; G commit -qm "chore: ignore plans and build info"
git push -q origin main
git switch -q -c feat-d
echo d > d.txt; G add d.txt; G commit -qm "feat: d"
git push -q -u origin feat-d
git switch -q main
G merge -q --no-ff -m "Merge branch 'feat-d'" feat-d
git push -q origin main
git push -q origin --delete feat-d
git worktree add -q .worktrees/feat-d feat-d
mkdir -p .worktrees/feat-d/.plans
echo "plan: only copy" > .worktrees/feat-d/.plans/notes.md
echo '{"v":1}' > .worktrees/feat-d/tsconfig.tsbuildinfo
