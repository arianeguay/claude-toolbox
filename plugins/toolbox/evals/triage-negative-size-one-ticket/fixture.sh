set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
$G init -q .
mkdir -p src
cat > src/status.js <<'JS'
function status(state) { console.log(`items: ${state.items.length}`); }
module.exports = { status };
JS
$G add src && $G commit -qm "Add status command"
