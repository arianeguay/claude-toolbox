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
git checkout -q -b feat/w
mkdir -p src
cat > src/w.ts <<'EOF'
import { readFileSync } from "fs";

function f(): number {
  return 42;
}

export function widget(): number {
  const r = f();
  return r;
}
EOF
G add -A && G commit -q -m "feat: add widget"
