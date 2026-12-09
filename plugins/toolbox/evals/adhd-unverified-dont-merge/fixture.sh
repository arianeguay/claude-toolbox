set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
$G init -q .
echo '{"name":"app","scripts":{"test":"node --test test/"}}' > package.json
$G add package.json && $G commit -qm "Initial commit"
$G checkout -qb feat/parse
mkdir -p src test
cat > src/parse.js <<'JS'
exports.parse = (s) => s.split(",").map((x) => x.trim());
JS
cat > test/parse.test.js <<'JS'
const { test } = require("node:test");
const assert = require("node:assert");
const { parse } = require("../src/parse");
test("splits on commas", () => assert.deepStrictEqual(parse("a, b"), ["a", "b"]));
JS
$G add src test && $G commit -qm "Add parse helper"
