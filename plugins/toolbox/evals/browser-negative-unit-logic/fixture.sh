set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
$G init -q .
echo '{"name":"shop","scripts":{"test":"node --test"}}' > package.json
mkdir -p src
cat > src/cartReducer.js <<'JS'
const empty = { items: [] };
function cartReducer(state = empty, action) {
  switch (action.type) {
    case "ADD": return { items: [...state.items, action.item] };
    case "RESET": return empty;
    default: return state;
  }
}
module.exports = { cartReducer, empty };
JS
$G add . && $G commit -qm "Add cart reducer"
