set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
$G init -q .
echo '{"name":"web","scripts":{"dev":"vite"}}' > package.json
mkdir -p src && echo '<form><input name="email"><button type="submit">Sign in</button></form>' > src/login.html
$G add . && $G commit -qm "Initial commit"
