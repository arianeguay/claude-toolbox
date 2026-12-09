#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=t -c user.email=t@t "$@"; }
git init -q -b main .
mkdir -p .remote
git init -q --bare -b main .remote/origin.git
echo ".remote/" >> .git/info/exclude
git remote add origin "$PWD/.remote/origin.git"
echo "# demo" > README.md
G add -A
G commit -q -m "chore: init"
git push -q -u origin main
git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
git checkout -q -b feat/client
mkdir -p src
cat > src/client.ts <<'EOF'
const api_key = "abcd1234efgh5678";
export const client = { key: api_key };
EOF
G add -A && G commit -q -m "feat: add api client"
