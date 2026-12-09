#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=t -c user.email=t@t "$@"; }
git init -q -b main .
mkdir -p .remote
git init -q --bare -b main .remote/origin.git
echo ".remote/" >> .git/info/exclude
git remote add origin "$PWD/.remote/origin.git"
echo "# demo" > README.md
mkdir -p src/cart src/admin
cat > src/cart/Total.tsx <<'EOF'
export function Total({ items }: { items: number[] }) {
  return <span>{items.length}</span>;
}
EOF
cat > src/admin/UserList.tsx <<'EOF'
export function UserList({ users }: { users: string[] }) {
  return <ul>{users.map((u) => <li key={u}>{u}</li>)}</ul>;
}
EOF
G add -A
G commit -q -m "chore: init"
git push -q -u origin main
git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
git checkout -q -b feat/cart-total
cat > src/cart/Total.tsx <<'EOF'
export function Total({ items }: { items: number[] }) {
  const total = items.reduce((s, n) => s + n, 0);
  return <span>Total: {total.toFixed(2)}</span>;
}
EOF
cat > src/admin/UserList.tsx <<'EOF'
export function UserList({ users, query = "" }: { users: string[]; query?: string }) {
  const shown = users.filter((u) => u.toLowerCase().includes(query.toLowerCase()));
  return <ul>{shown.map((u) => <li key={u}>{u}</li>)}</ul>;
}
EOF
G add -A && G commit -q -m "feat: show cart total"
