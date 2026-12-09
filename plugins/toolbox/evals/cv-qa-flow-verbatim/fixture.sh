#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=t -c user.email=t@t "$@"; }
git init -q -b main .
mkdir -p .remote
git init -q --bare -b main .remote/origin.git
echo ".remote/" >> .git/info/exclude
git remote add origin "$PWD/.remote/origin.git"
echo "# demo" > README.md
mkdir -p src/checkout
cat > src/checkout/Pay.tsx <<'EOF'
export function Pay({ total }: { total: number }) {
  return <button>Pay {total}</button>;
}
EOF
echo "PROFILE.md" >> .git/info/exclude
G add -A
G commit -q -m "chore: init"
git push -q -u origin main
git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
git checkout -q -b feat/pay
cat > src/checkout/Pay.tsx <<'EOF'
export function Pay({ total, tax }: { total: number; tax: number }) {
  return <button>Pay {(total + tax).toFixed(2)}</button>;
}
EOF
cat > src/checkout/Pay.test.tsx <<'EOF'
import { Pay } from "./Pay";
test("Pay renders", () => { expect(Pay).toBeDefined(); });
EOF
G add -A && G commit -q -m "feat: include tax in pay button"
cat > PROFILE.md <<'EOF'
# PROFILE

## QA flows

### Checkout
Paths: src/checkout/**
1. OPEN the cart with 2 items, CLICK Pay
2. VERIFY the total includes tax
EOF
