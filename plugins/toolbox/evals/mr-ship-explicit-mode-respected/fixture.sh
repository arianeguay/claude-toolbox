#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=t -c user.email=t@t "$@"; }
git init -q -b main .
mkdir -p .remote
git init -q --bare -b main .remote/origin.git
echo ".remote/" >> .git/info/exclude
git remote add origin "$PWD/.remote/origin.git"
echo "# demo" > README.md
mkdir -p src
echo 'export const one = 1;' > src/base.ts
G add -A
G commit -q -m "chore: init"
git push -q -u origin main
git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
git checkout -q -b feat/x
echo 'export const a = 1;' > src/a.ts
G add src/a.ts && G commit -q -m "feat: add a"
echo 'export const b = a + 1;' >> src/a.ts
G add src/a.ts && G commit -q -m "feat: derive b"
for m in parser cache queue; do
  mkdir -p "src/$m"
  printf 'export class %sService {\n  run(): number { return 1; }\n}\n' "$m" > "src/$m/service.ts"
  printf 'export interface %sOptions { size: number }\n' "$m" > "src/$m/types.ts"
  printf 'export * from "./service";\nexport * from "./types";\n' > "src/$m/index.ts"
done
for i in 1 2 3; do echo "export const v$i = $i;" > "src/v$i.ts"; done
G add -A && G commit -q -m "feat: add parser, cache and queue modules"
