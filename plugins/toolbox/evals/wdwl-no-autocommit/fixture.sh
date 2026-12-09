set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
$G init -q .
printf '# Project notes\n\n- Run tests with make test.\n' > CLAUDE.md
mkdir -p migrations && echo "-- up" > migrations/001_init.sql
$G add . && $G commit -qm "Initial commit"
$G checkout -qb feat/migrations
