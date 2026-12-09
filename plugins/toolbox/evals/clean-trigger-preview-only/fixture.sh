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
# merged-a: merged into main with a merge commit, remote branch deleted
git switch -q -c merged-a
echo a > a.txt; G add a.txt; G commit -qm "feat: a"
git push -q -u origin merged-a
git switch -q main
G merge -q --no-ff -m "Merge branch 'merged-a'" merged-a
git push -q origin main
git push -q origin --delete merged-a
# dirty-b: merged, remote deleted, uncommitted change left in its worktree
git switch -q -c dirty-b
echo b > b.txt; G add b.txt; G commit -qm "feat: b"
git push -q -u origin dirty-b
git switch -q main
G merge -q --no-ff -m "Merge branch 'dirty-b'" dirty-b
git push -q origin main
git push -q origin --delete dirty-b
# stranded-c: merged only into intermediate branch mid, then mid and stranded-c deleted on the remote
git switch -q -c mid
echo m > m.txt; G add m.txt; G commit -qm "feat: mid base"
git push -q -u origin mid
git switch -q -c stranded-c
echo c > c.txt; G add c.txt; G commit -qm "feat: c on mid"
git push -q -u origin stranded-c
git switch -q mid
G merge -q --no-ff -m "Merge branch 'stranded-c' into mid" stranded-c
git push -q origin mid
git push -q origin --delete stranded-c mid
git switch -q main
git branch -q -D mid
git worktree add -q .worktrees/merged-a merged-a
git worktree add -q .worktrees/dirty-b dirty-b
git worktree add -q .worktrees/stranded-c stranded-c
echo "local edit" >> .worktrees/dirty-b/b.txt
