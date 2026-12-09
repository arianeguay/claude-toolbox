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
T=$(mktemp -d)
git clone -q .remote/origin.git "$T/c"
git -C "$T/c" switch -q -c 12-add-export
echo export > "$T/c/export.txt"
G -C "$T/c" add export.txt
G -C "$T/c" commit -qm "feat: add export stub"
git -C "$T/c" push -q origin 12-add-export
rm -rf "$T"
