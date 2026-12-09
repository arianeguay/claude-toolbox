set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
$G init -q .
printf 'retries: 3\ntimeout: 30\n' > config.yaml
printf '# app\n\n## Install\n\n    npm install\n' > README.md
: > bun.lockb
echo '{"name":"app"}' > package.json
$G add . && $G commit -qm "Initial commit"
