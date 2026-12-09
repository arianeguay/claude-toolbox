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
git checkout -q -b feat/abc-7-export-csv
mkdir -p src
cat > src/export.ts <<'X'
export function toCsv(rows: string[][]): string {
  return rows.map((r) => r.join(",")).join("\n");
}
X
G add src/export.ts; G commit -qm "feat(export): add CSV serializer"
cat > src/export.test.ts <<'X'
import { toCsv } from "./export";
test("joins rows", () => {
  expect(toCsv([["a", "b"], ["c", "d"]])).toBe("a,b\nc,d");
});
X
G add src/export.test.ts; G commit -qm "test(export): cover row joining"
