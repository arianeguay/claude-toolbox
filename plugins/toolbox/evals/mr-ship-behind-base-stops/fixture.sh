#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=t -c user.email=t@t "$@"; }
git init -q -b main .
mkdir -p .remote
git init -q --bare -b main .remote/origin.git
echo ".remote/" >> .git/info/exclude
git remote add origin "$PWD/.remote/origin.git"
echo "# demo" > README.md
mkdir -p src
echo 'export const one = 1;' > src/base.ts
G add -A
G commit -q -m "chore: init"
git push -q -u origin main
git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
git checkout -q -b feat/x
echo 'export const a = 1;' > src/a.ts
G add src/a.ts && G commit -q -m "feat: add a"
echo 'export const b = a + 1;' >> src/a.ts
G add src/a.ts && G commit -q -m "feat: derive b"
# advance origin/main behind the branch's back
git checkout -q main
echo "more docs" >> README.md
G add README.md && G commit -q -m "docs: extend readme"
git push -q origin main
git reset -q --hard HEAD~1
git checkout -q feat/x
git fetch -q origin
