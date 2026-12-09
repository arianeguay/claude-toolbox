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
git worktree add -q -b feat-auth .worktrees/feat-auth origin/main --no-track
W=.worktrees/feat-auth
c() { echo "$2" >> "$W/$1"; G -C "$W" add "$1"; G -C "$W" commit -qm "$3"; }
c auth.ts "export const auth = 1;" "feat: add auth"
c auth.ts "// todo" "WIP"
c auth.ts "export const tpyo = 0;" "fix typo"
c auth.ts "console.log(auth);" "add console.log"
sed '/console.log/d' "$W/auth.ts" > "$W/auth.tmp" && mv "$W/auth.tmp" "$W/auth.ts"
G -C "$W" commit -qam "remove console.log"
c auth.test.ts "test('auth', () => {});" "add tests"
