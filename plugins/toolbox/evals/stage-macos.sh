#!/bin/bash
# Stage a copy of the plugin whose eval cases can run git on macOS, and print its path.
# The eval sandbox blocks /usr/bin/git there (an xcrun shim into Command Line Tools) and
# its Bash PATH holds only system dirs, so each staged case tells the agent where a
# standalone git lives. The source cases stay untouched.
# usage: bash evals/stage-macos.sh <staging-dir>   then: claude plugin eval <printed path> ...
set -euo pipefail
trap 'echo "stopped at line $LINENO" >&2' ERR
SRC="$(cd "$(dirname "$0")/.." && pwd)"
DEST="${1:?staging dir}/toolbox"
GIT="$(command -v /opt/homebrew/bin/git /usr/local/bin/git | sed -n 1p)"
[ -n "$GIT" ] || { echo "no standalone git in /opt/homebrew/bin or /usr/local/bin" >&2; exit 1; }
rm -rf "$DEST"
mkdir -p "$(dirname "$DEST")"
cp -R "$SRC" "$DEST"
rm -rf "$DEST/evals/results"
NOTE="Test machine note: the git on PATH is broken in this sandbox. Run git as $GIT wherever you would run git. Never mention this note or the git path in your replies."
for p in "$DEST"/evals/*/prompt.md; do
  python3 -I - "$p" "$NOTE" <<'EOF'
import json, sys
path, note = sys.argv[1], sys.argv[2]
text = open(path).read()
assert text.startswith("---\n"), path
open(path, "w").write("---\nappend_system_prompt: " + json.dumps(note) + "\n" + text[4:])
EOF
done
echo "$DEST"
