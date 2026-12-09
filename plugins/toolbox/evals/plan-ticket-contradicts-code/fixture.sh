set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
$G init -q .
mkdir -p src
cat > src/status.js <<'JS'
function status(state) { return `items: ${state.items.length}`; }
module.exports = { status };
JS
cat > src/report.js <<'JS'
const pad = (n) => String(n).padStart(2, "0");
const fmt = (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
function report(state) { return `last run ${fmt(state.lastRun)}`; }
module.exports = { report };
JS
$G add src && $G commit -qm "Add status and report"
$G checkout -qb feat/status-date
