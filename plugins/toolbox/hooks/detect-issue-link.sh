#!/usr/bin/env bash
# UserPromptSubmit hook: when a prompt is *nothing but* tracker issue references,
# remind the model that one reference means "run start-issue end to end" and several
# mean "run start-batch on them".
#
# Every word of the prompt must be an issue reference or one of a few filler words
# ("start this", "commence ça"), with at most two fillers. Anything else ("close
# GRA-12", "what's the status of ABC-12?") is a real instruction and gets no hint.
# The reminder stays conditional anyway: the model still makes the call.
set -euo pipefail

input=$(cat)
prompt=$(printf '%s' "$input" | jq -r '.prompt // empty' 2>/dev/null) || exit 0
[ -n "$prompt" ] || exit 0
cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null) || cwd=
[ -n "$cwd" ] || cwd=$PWD

# TICKET_PREFIX narrows bare keys to this repo's tracker; PROFILE.md is per repo, else per machine.
prefix=
root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null) || root=
for profile in ${root:+"$root/PROFILE.md"} "$HOME/.claude/PROFILE.md"; do
  [ -f "$profile" ] || continue
  prefix=$(sed -n 's/^TICKET_PREFIX=\([A-Za-z0-9]*\).*/\1/p' "$profile" | sed -n 1p)
  break
done

url_re='^https?://(linear\.app/[^[:space:]]+/issue/[A-Za-z]+-[0-9]+|(www\.)?github\.com/[^[:space:]]+/issues/[0-9]+|[^[:space:]]*gitlab[^[:space:]]*/-/issues/[0-9]+)([/?#][^[:space:]]*)?$'
# Case-sensitive: under -i, a hostname like "hades-2" read as a key.
if [ -n "$prefix" ]; then key_re="^$prefix-[0-9]+$"; else key_re='^[A-Z]{2,}-[0-9]+$'; fi
standard_re='^(UTF|ISO|SHA|RFC|CVE|AES)-'

refs=
fillers=0
set -f
for word in $(printf '%s' "$prompt" | tr ',' ' '); do
  word=$(printf '%s' "$word" | sed -e 's/^[("<'"'"']*//' -e 's/[.,!?:;)">'"'"']*$//')
  [ -n "$word" ] || continue
  if printf '%s' "$word" | grep -qiE "$url_re" \
    || { printf '%s' "$word" | grep -qE "$key_re" && ! printf '%s' "$word" | grep -qE "$standard_re"; }; then
    printf '%s\n' "$refs" | grep -qFx -- "$word" || refs="$refs$word"$'\n'
    continue
  fi
  case $(printf '%s' "$word" | tr '[:upper:]' '[:lower:]') in
    start|go|do|this|it|these|them|please|pls|ok|okay|now|and|let\'s|lets|commence|fais|fais-le|vas-y|ça|ca|ces|et|stp)
      fillers=$((fillers + 1)) ;;
    *) exit 0 ;;
  esac
done

[ -n "$refs" ] && [ "$fillers" -le 2 ] || exit 0
count=$(printf '%s' "$refs" | grep -c .)
list=$(printf '%s' "$refs" | paste -sd ' ' -)

if [ "$count" -eq 1 ]; then
  cat <<CTX
If this prompt is a bare tracker issue reference ($list) with no other instruction, it
means: run the \`start-issue\` skill end to end (read the issue, create the worktree on
the tracker's branch name, move it to In Progress, build it, open the PR, move it to In
Review). Don't ask between steps; stop only where that skill says to stop.
CTX
else
  cat <<CTX
If this prompt is only a list of tracker issue references ($list) with no other
instruction, it means: run the \`start-batch\` skill on them end to end. Don't ask
between steps; stop only where that skill says to stop.
CTX
fi
