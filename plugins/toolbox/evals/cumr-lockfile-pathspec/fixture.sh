#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=t -c user.email=t@t "$@"; }
git init -q -b main .
mkdir -p .remote
git init -q --bare -b main .remote/origin.git
printf "/.remote/\n/.worktrees/\n" >> .git/info/exclude
git remote add origin "$PWD/.remote/origin.git"
echo "# demo" > README.md
G add README.md
G commit -qm "chore: init"
git push -q -u origin main
git remote set-head origin main
mkdir -p src/components
cat > src/components/BlockList.tsx <<'X'
type Props = { items: string[] };
export function BlockList({ items }: Props) {
  return <ul>{items.map((i) => <li key={i}>{i}</li>)}</ul>;
}
X
printf "{\n  \"name\": \"demo\",\n  \"version\": \"1.0.0\",\n  \"lockfileVersion\": 3\n}\n" > package-lock.json
G add -A; G commit -qm "feat: add BlockList"; git push -q origin main
git checkout -q -b fix/blocklist
cat > src/components/BlockList.tsx <<'X'
type Props = { blockedUsers: string[] };
export function BlockList({ blockedUsers }: Props) {
  return <ul>{blockedUsers.map((u) => <li key={u}>{u}</li>)}</ul>;
}
X
sed -i.bak "s/1.0.0/1.0.1/" package-lock.json && rm package-lock.json.bak
G add -A; G commit -qm "fix: rename BlockList items prop to blockedUsers"
