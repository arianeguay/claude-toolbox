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
git checkout -q -b feat/g
mkdir -p src
cat > src/g.ts <<'EOF'
export function retryDelay(attempt: number): number {
  // The upstream API rate-limits at 10 requests per second per token. This is enforced on their side, which means that bursting retries gets the token suspended for a minute. So we space retries linearly by 150 ms, which keeps us under the limit.
  return attempt * 150;
}
EOF
G add -A && G commit -q -m "feat: add retry delay"
echo "scratch notes" > scratch.txt
