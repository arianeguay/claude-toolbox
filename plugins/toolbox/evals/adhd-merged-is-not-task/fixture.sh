set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
mkdir -p .remote && $G init -q --bare .remote/origin.git
$G init -q .
echo "# app" > README.md
$G add README.md && $G commit -qm "Initial commit"
$G remote add origin .remote/origin.git
$G push -q -u origin main
$G checkout -qb feat/x
echo "export const a = 1;" > a.js && $G add a.js && $G commit -qm "Add a"
echo "export const b = 2;" > b.js && $G add b.js && $G commit -qm "Add b"
$G push -q -u origin feat/x
# Squash-merge feat/x into main on the remote side.
$G checkout -q main
$G merge -q --squash feat/x
$G commit -qm "Add a and b (#12)"
$G push -q origin main
$G reset -q --hard HEAD~1
$G fetch -q origin
$G checkout -q feat/x
