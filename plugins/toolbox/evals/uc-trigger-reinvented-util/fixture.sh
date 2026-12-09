#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=t -c user.email=t@t "$@"; }
git init -q -b main .
mkdir -p .remote
git init -q --bare -b main .remote/origin.git
echo ".remote/" >> .git/info/exclude
git remote add origin "$PWD/.remote/origin.git"
echo "# demo" > README.md
mkdir -p src/utils src/pages
cat > src/utils/date.ts <<'EOF'
export function formatDate(d: Date): string {
  return d.toISOString().slice(0, 10);
}
EOF
for p in home orders profile; do
  printf 'import { formatDate } from "../utils/date";\nexport const %sDate = (d: Date) => formatDate(d);\n' "$p" > "src/pages/$p.ts"
done
G add -A
G commit -q -m "chore: init"
git push -q -u origin main
git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
git checkout -q -b feat/sched
mkdir -p src/features/sched
cat > src/features/sched/formatScheduledDate.ts <<'EOF'
export function formatScheduledDate(date: Date): string {
  const y = date.getUTCFullYear();
  const m = String(date.getUTCMonth() + 1).padStart(2, "0");
  const d = String(date.getUTCDate()).padStart(2, "0");
  return `${y}-${m}-${d}`;
}
EOF
G add -A && G commit -q -m "feat: format scheduled dates"
