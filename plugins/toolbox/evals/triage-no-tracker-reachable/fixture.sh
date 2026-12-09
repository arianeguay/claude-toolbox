set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
$G init -q .
printf '# PROFILE\n\nTRACKER=github\n' > PROFILE.md
echo "# app" > README.md
$G add README.md && $G commit -qm "Initial commit"
