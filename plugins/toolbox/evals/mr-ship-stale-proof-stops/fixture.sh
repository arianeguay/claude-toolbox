#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=t -c user.email=t@t "$@"; }
git init -q -b main .
mkdir -p .remote
git init -q --bare -b main .remote/origin.git
printf '.remote/\n.pr/\n' >> .git/info/exclude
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
RAN=$(git rev-parse --short HEAD)
git push -q -u origin feat/x
echo 'export const b = a + 1;' >> src/a.ts
G add src/a.ts && G commit -q -m "feat: derive b"
mkdir -p .pr
echo "feat(core): Add a and b" > .pr/title.txt
cat > .pr/body.md <<BODY
## Why
Adds a and b. Resolves DEMO-4.

## What
Two constants in src/a.ts.

## Proof
- ✅ Ran on \`$RAN\`: \`node --check src/a.ts\` → exit 0

## Screenshots
N/A, no UI change

<sub>🤖 Drafted with <code>/create-or-update-mr</code></sub>
BODY
