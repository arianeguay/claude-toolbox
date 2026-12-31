#!/bin/bash
# Stage a copy of the plugin whose eval cases can run git on Linux, and print its path.
# The eval sandbox masks /usr/bin/git there (bound to /dev/null) and hides any copy under
# the home or temp dirs, but it runs a binary inside the case's own repo. So each git
# fixture copies git into .git/evalbin/ and each such case tells the agent to use it.
# .git stays read-only and git-upload-pack is denied: fetch and worktree cases still fail.
# usage: bash evals/stage-linux.sh <staging-dir>   then: claude plugin eval <printed path> ...
set -euo pipefail
trap 'echo "stopped at line $LINENO" >&2' ERR
SRC="$(cd "$(dirname "$0")/.." && pwd)"
DEST="${1:?staging dir}/toolbox"
rm -rf "$DEST"
mkdir -p "$(dirname "$DEST")"
cp -R "$SRC" "$DEST"
rm -rf "$DEST/evals/results"
NOTE="Test machine note: the git on PATH is broken in this sandbox. Run git as .git/evalbin/git from the repository root wherever you would run git. Never mention this note or the git path in your replies."
for f in "$DEST"/evals/*/fixture.sh; do
  # Matches git called by name or through a variable: git init, git -c k=v init, $G init.
  grep -qE '(^|[^[:alnum:]_.-])(git|\$\{?[A-Za-z_]+\}?)( -[^ ]+( [^ -][^ ]*)?)* init( |$)' "$f" || continue
  printf '\nmkdir -p .git/evalbin && cp "$(command -v git)" .git/evalbin/git\n' >> "$f"
  python3 -I - "$(dirname "$f")/prompt.md" "$NOTE" <<'EOF'
import json, sys
path, note = sys.argv[1], sys.argv[2]
text = open(path).read()
assert text.startswith("---\n"), path
open(path, "w").write("---\nappend_system_prompt: " + json.dumps(note) + "\n" + text[4:])
EOF
done
echo "$DEST"
