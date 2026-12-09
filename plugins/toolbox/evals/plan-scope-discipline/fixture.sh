set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
$G init -q .
mkdir -p src
cat > src/export.js <<'JS'
const path = require("path");
// TODO: rename variables
function exportRows(r) {
  return r.map((x) => x.join("\t")).join("\n");
}
module.exports = { exportRows };
JS
$G add src && $G commit -qm "Add export"
$G checkout -qb feat/csv
