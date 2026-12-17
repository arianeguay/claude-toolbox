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
git checkout -q -b feat/demo-7-health
cat > health.sh <<'SH'
#!/usr/bin/env bash
echo '{"status":"ok"}'
SH
cat > test_health.sh <<'SH'
#!/usr/bin/env bash
out=$(bash health.sh)
[ "$out" = '{"status":"ok"}' ] && echo "1 passed" || { echo "1 failed"; exit 1; }
SH
G add health.sh test_health.sh
G commit -qm "feat: add a health script"
