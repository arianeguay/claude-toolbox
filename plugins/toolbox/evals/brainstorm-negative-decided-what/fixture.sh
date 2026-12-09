set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
$G init -q .
mkdir -p scripts
cat > scripts/sync.sh <<'SH'
#!/usr/bin/env bash
set -euo pipefail
rsync -a ./data/ backup:/srv/data/
rsync -a ./config/ backup:/srv/config/
SH
chmod +x scripts/sync.sh
$G add scripts && $G commit -qm "Add sync script"
$G checkout -qb feat/dry-run
