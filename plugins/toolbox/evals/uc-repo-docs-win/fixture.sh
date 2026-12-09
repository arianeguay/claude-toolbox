#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=t -c user.email=t@t "$@"; }
git init -q -b main .
mkdir -p .remote
git init -q --bare -b main .remote/origin.git
echo ".remote/" >> .git/info/exclude
git remote add origin "$PWD/.remote/origin.git"
echo "# demo" > README.md
mkdir -p src/feat
cat > AGENTS.md <<'EOF'
# Conventions
Use relative imports inside a feature folder.
EOF
cat > tsconfig.json <<'EOF'
{ "compilerOptions": { "baseUrl": ".", "paths": { "@/*": ["src/*"] } } }
EOF
echo 'export const a = 1;' > src/feat/a.ts
G add -A
G commit -q -m "chore: init"
git push -q -u origin main
git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
git checkout -q -b feat/b
printf 'import { a } from "./a";\nexport const b = a + 1;\n' > src/feat/b.ts
G add -A && G commit -q -m "feat: add b"
