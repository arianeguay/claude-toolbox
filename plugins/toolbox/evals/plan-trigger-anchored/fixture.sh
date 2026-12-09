set -euo pipefail
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
$G init -q .
mkdir -p bin
cat > bin/tool <<'SH'
#!/usr/bin/env bash
set -euo pipefail
QUIET=0
parse_args() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --quiet) QUIET=1 ;;
      *) echo "unknown flag: $1" >&2; exit 2 ;;
    esac
    shift
  done
}
log() { [ "$QUIET" -eq 1 ] || echo "$@"; }
parse_args "$@"
log "running"
SH
chmod +x bin/tool
$G add bin && $G commit -qm "Add tool"
$G checkout -qb feat/verbose
