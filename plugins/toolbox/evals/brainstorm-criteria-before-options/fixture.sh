set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
$G init -q .
mkdir -p src
cat > src/api.js <<'JS'
async function getUser(id) { return (await fetch(`https://api.example.test/users/${id}`)).json(); }
async function getOrders(id) { return (await fetch(`https://api.example.test/users/${id}/orders`)).json(); }
module.exports = { getUser, getOrders };
JS
$G add src && $G commit -qm "Add API client"
