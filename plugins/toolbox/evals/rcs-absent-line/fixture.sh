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
mkdir -p src
for i in $(seq 1 90); do
  if [ "$i" -eq 80 ]; then echo "function legacy() {}"; else echo "// line $i"; fi
done > src/a.ts
G add src/a.ts; G commit -qm "feat: add a.ts"; git push -q origin main
git checkout -q -b feat/a
sed -i.bak "s|^// line \([1-9]\)$|// changed line \1|; s|^// line 10$|// changed line 10|" src/a.ts && rm src/a.ts.bak
G add src/a.ts; G commit -qm "refactor: reword header"
git diff main HEAD > mr.diff
