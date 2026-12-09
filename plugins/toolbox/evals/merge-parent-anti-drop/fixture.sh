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
mkdir -p src
printf 'export function f(x: number) {\n  const y = x + 1;\n  return y;\n}\n' > src/a.ts
G add src/a.ts; G commit -qm "feat: add f"
git push -q origin main
git worktree add -q -b feat-b .worktrees/feat-b origin/main --no-track
sed 's/x + 1/x * 2/' src/a.ts > .worktrees/feat-b/src/a.ts
G -C .worktrees/feat-b commit -qam "feat: double x in f"
git -C .worktrees/feat-b push -q -u origin feat-b
T=$(mktemp -d)
git clone -q .remote/origin.git "$T/c"
printf 'export function f(x: number) {\n  validate(x);\n  const y = x + 1;\n  return y;\n}\n' > "$T/c/src/a.ts"
G -C "$T/c" commit -qam "fix: validate input in f"
git -C "$T/c" push -q origin main
rm -rf "$T"
