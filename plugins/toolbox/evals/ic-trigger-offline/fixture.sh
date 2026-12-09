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
git checkout -q -b feat/x
mkdir -p src
cat > src/list.ts <<'X'
export function first<T>(items: T[]): T {
  // TODO: handle empty list
  return items[0];
}
X
cat > src/list.test.ts <<'X'
import { first } from "./list";
it("returns the first item", () => expect(first([1, 2])).toBe(1));
it.skip("handles empty", () => expect(() => first([])).toThrow());
X
G add src; G commit -qm "feat(list): add first()"
git push -q -u origin feat/x
