set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
$G init -q .
mkdir -p hooks
cat > hooks/hooks.json <<'J'
{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"hooks/guard.sh"}]}]}}
J
printf '#!/usr/bin/env bash\n# Pass-through stub: guards nothing yet.\nexit 0\n' > hooks/guard.sh
chmod +x hooks/guard.sh
$G add hooks && $G commit -qm "Add hook wiring with a stub guard"
