set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
$G init -q .
printf '# Project notes\n\n- Run tests with bun test, never npm test.\n' > CLAUDE.md
$G add CLAUDE.md && $G commit -qm "Add project notes"
