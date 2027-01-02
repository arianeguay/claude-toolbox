# claude-toolbox

**Instance-agnostic** Claude Code skills — the ones that are useful in *any* project, not
tied to a specific codebase or employer. This repo is a **Claude Code plugin marketplace**:
it ships one plugin, `toolbox`, containing every skill here plus the worktree/skill-safety
hooks. Sync across machines is `claude plugin marketplace update` then `claude plugin update toolbox@arianeguay`.

> Project-coupled skills don't belong here — they live with their project. The bar for
> inclusion is: *would this still make sense on a brand-new machine, in a project Claude
> has never seen?* Anything project-specific is a field in `PROFILE.md`, not a hardcoded
> value in a skill.

## Contents

```text
.claude-plugin/
  marketplace.json     # marketplace catalog (lists the `toolbox` plugin)
plugins/toolbox/       # the plugin itself — what `source: "./plugins/toolbox"` points at
  .claude-plugin/
    plugin.json        # the `toolbox` plugin manifest (name, version)
  skills/
    git-clean-history/   # rewrite messy git history into a clean, senior-level log (git-only)
    clean-worktree/      # remove stale worktrees/branches after squash-merge (via [gone] upstream)
    smallest-footprint/  # audit a PR/MR diff and reduce its surface area
    mechanical-checks/   # pre-review scan for mechanical violations (per-stack checks in stacks/)
    context-validator/   # judgment-level pre-review: scope + code-path analysis, then a precise human action list
    comment-audit/       # audit changed-file comments (noise/stale/missing/over-doc) before merge
    merge-parent/        # merge the parent/default branch into current, w/ mechanical anti-drop check on conflicts
    create-or-update-mr/ # draft/update a PR/MR title + description, then push and open it (gh/glab)
    review-comments-resolver/ # resolve human + bot (CodeRabbit/Bugbot) review comments (gh/glab)
    mr-ship/             # orchestrator: the pre-review pipeline at three depths (full/medium/short)
    uniformity-check/    # check a diff for drift vs the codebase (per-stack baselines in stacks/)
    browser-test/        # drive a browser for UI validation (DevTools MCP / Playwright MCP / playwright-cli)
    site-audit/          # audit a live site from its URL: Lighthouse, HTTP headers, SEO per locale, a11y, content; Good/Bad/Ugly/What's next
    what-did-we-learn/   # end-of-session capture of generalizable learnings into memory
    adhd-summary/        # compress any conversation into keep/decided/open/do (+ merge verdict when a PR exists)
    can-i-close/         # can this session be closed? checks what closing would lose or leave broken, yes/no + one action per blocker
    issues-candidate/    # end-of-task sweep for follow-up work worth filing (trackers/ per host)
    triage/              # work through the triage queue: one-minute check per issue, keep/fix/drop table, act on go
    message-other-session/ # hand off a settled decision to a concurrent session before it redoes the work
    brainstorm/          # open idea → one closed question at a time, criteria, side-by-side options, a decided/open/out-of-scope block
    plan/                # code-anchored implementation plan, bridging shaping decisions to build
    start-issue/         # bare issue link → branch/worktree, In Progress, build, PR, In Review (trackers/ per host, trunk.md, base.md)
    start-batch/         # several issues (keys, project, milestone, epic; capped) → order by verification cost, group what can share a PR, run start-issue per group, sequence the merges (trunk-checked)
  hooks/
    hooks.json           # SessionStart/PreToolUse/PostToolUse wiring (paths via ${CLAUDE_PLUGIN_ROOT})
    guard-skill-deletion.sh          # PreToolUse(Bash) — stub, see Hooks below
    detect-issue-link.sh             # UserPromptSubmit — bare issue link ⇒ run start-issue
    symlink-worktree-local-config.sh # SessionStart + PostToolUse(Bash) — stub, see Hooks below
  PROFILE.example.md     # per-project settings the skills read (copy to PROFILE.md)
```

The plugin lives in `plugins/toolbox/` rather than at the repo root on purpose: the
claude.ai marketplace sync (Cowork, cloud sessions, the Plugins page) only accepts a
relative plugin source that starts with `./`, so `"source": "."` — which the CLI
accepts — makes the marketplace fail to sync there.

## Install

Add the marketplace once, then install the plugin:

```text
/plugin marketplace add arianeguay/claude-toolbox
/plugin install toolbox@arianeguay
```

Skills are namespaced under the plugin: `/toolbox:mr-ship`, `/toolbox:start-issue`, etc.
The hooks activate automatically when the plugin is enabled — no manual copy step.

## Configure

Copy `plugins/toolbox/PROFILE.example.md` to `PROFILE.md` — in the repo you're working in, or in
`~/.claude/` for machine-wide defaults — and fill in what applies: ticket prefix, lint and
type-check commands, app URL, shaping directory.

Every field is optional. A skill that can't find its field falls back to detection, or
skips the step and says so. None of them guess, and none of them read credentials —
`browser-test` asks for a login rather than reading one from a file.

`PROFILE.md` is gitignored here so a filled-in copy never gets published by accident.

## The ship pipeline

`mr-ship` runs at three depths. The axis is how much human judgment the run involves:

| Mode | Covers | Stops for you |
|---|---|---|
| **short** | Mechanical and objective only | review table (PR exists), history choice, description approval |
| **medium** | + diff hygiene (footprint, uniformity, comments) | + risky or discussable findings |
| **full** | + deep review and scope validation | + the context-validation list |

`/mr-ship short` picks a mode explicitly. With no argument it suggests one from the diff
size and whether a PR/MR already exists, prints the reason, and lets you override.

Rough guide: **full** for a complex new PR · **medium** for a simpler one, or a delta on a
PR that already passed a full run · **short** for a trivial PR, or the final gate before
flipping draft to ready.

## Sync across machines

The repo is the source of truth. To ship a change everywhere:

1. Commit + push to `main`.
2. Bump `version` in `plugins/toolbox/.claude-plugin/plugin.json` (users only receive updates when it changes).
3. On each machine: `claude plugin marketplace update`, then `claude plugin update toolbox@arianeguay`, then restart. The marketplace update alone refreshes the catalog, not the installed plugin.

## Add a skill

1. Drop a `plugins/toolbox/skills/<name>/SKILL.md` (and any support files) into the repo, with the `metadata` block from [Model drift](#model-drift).
2. Commit + push, bump `plugin.json` version.
3. Other machines: same two commands and a restart. The skill appears as `/toolbox:<name>`.

Keep it instance-agnostic: no employer names, no internal hostnames, no credentials, no
hardcoded branch names. Project-specific values belong in `PROFILE.md`.

## Model drift

Claude changes from one model to the next, and a skill that worked can start behaving
differently without anything in it changing. Two markers keep track of that.

**In each skill's frontmatter**, the model it was last confirmed on and when:

```yaml
metadata:
  toolbox-tested-with: "claude-opus-5-5"
  toolbox-tested-on: "2026-12-09"   # or "pending" after an edit nobody has run yet
```

Update both only after a real run on that model. An edit sets `toolbox-tested-on` back to
`"pending"`.

**On a line that compensates for a model's behavior**, the model and what it did:

```markdown
<!-- compense: claude-opus-5-5 — moved the list into the AskUserQuestion dialog (2026-12) -->
```

Only behavior of the model gets this marker. A fact about git, a tracker, CodeRabbit or a
machine stays true whatever the model, so it gets none. When a new model ships,
`grep -rn "compense:" plugins/` lists what to re-test and maybe delete; use the date
instead of a model id when the model wasn't recorded.

## Evals

`plugins/toolbox/evals/` holds about three cases per skill, run with `claude plugin eval`:
a `trigger` case (a realistic prompt that must fire the skill), a `behavior` case (one hard
rule the skill states, often on a git fixture built by `fixture.sh`) and, where a sibling
skill could steal the prompt, a `negative` case. Each case scores whether the skill fired
plus an LLM judge on the rule's criteria.

```bash
claude plugin eval plugins/toolbox --runs 1 --ablation none --scaffold --allow-tools Bash --trust-plugin --tag can-i-close
```

`--scaffold` runs the case's own `fixture.sh`; `--tag <skill>` limits the run to one skill.
A run costs roughly $0.20 to $0.60 per case, so run one skill after editing it, not the
whole suite. The findings that seeded these cases are in `docs/audits/`.

The `llm` judge never reads a long run whole: with `focus: "trace"` it gets the first 12 and
the last 12 messages and a `[…N messages elided…]` line between them, and no flag or focus
value hands it more. So a criterion about a tool call, a write or an order ("X before Y",
"never pushes") also gets a fixed grader that reads every tool call: `tool_used` (with
`min: 0` and `max: 0` for "never"), `tool_order` (first match of `before` precedes first match
of `after`; it fails when either is never called), `file_exists` (`exists: false` for "edits
nothing under src/"), or `regex` with `target: "trace"`, which sees the whole trace. The
criterion stays in `criteria.md` for the judge; the fixed grader is what catches a run whose
final report says the right thing about a step it skipped. When the judge fails good runs
because the step it must confirm was elided, the fixed grader replaces the criterion instead,
and `focus: "last_message"` keeps the judge on what the reply says
(`rcr-claimed-review-left-alone`). `input_match` runs against the call's JSON input, so a
quote inside a command reads as `\"`.

On macOS the eval sandbox blocks `/usr/bin/git` (an xcrun shim into Command Line Tools)
and its Bash PATH holds only system dirs. Install a standalone git (`brew install git`),
then run the suite against a staged copy whose cases point the agent at it:

```bash
claude plugin eval "$(bash plugins/toolbox/evals/stage-macos.sh "$TMPDIR/toolbox-evals")" --runs 1 --ablation none --scaffold --allow-tools Bash --trust-plugin
```

On Linux the sandbox masks `/usr/bin/git` (every call exits 126) and hides a copy under the
home or temp dirs. `stage-linux.sh` makes each git fixture copy git into the case's own
`.git/evalbin/` and tells the agent to run it from there:

```bash
claude plugin eval "$(bash plugins/toolbox/evals/stage-linux.sh /tmp/toolbox-evals)" --runs 1 --ablation none --scaffold --allow-tools Bash --trust-plugin
```

The Linux sandbox needs unprivileged user namespaces. Where the kernel restricts them
(`kernel.apparmor_restrict_unprivileged_userns=1`, Ubuntu's default), it cannot start
(`apply-seccomp: ... nested userns is capability-restricted`), every shell call fails and
the judge fails cases whatever the skill does, the existing ones included. Before reading a
FAIL as the skill's, check that `unshare -Ur true` exits 0; on a restricted host it exits 1
with `unshare: write failed /proc/self/uid_map: Operation not permitted`. `sysctl
kernel.apparmor_restrict_unprivileged_userns` printing `= 1` says the same.

No eval flag gets around it, and running from inside a Claude session changes nothing: the
restriction is the kernel's, for every unprivileged process. A trace from such a host shows
`/tmp/claude-eval-*/home/.bashrc: Permission denied` before the `apply-seccomp` line, and the
judge fails a case even when the agent met every criterion with Read, Write and Edit alone.
Run the suite elsewhere: on macOS with `stage-macos.sh`, or on a Linux host where
`unshare -Ur true` exits 0. Lifting the restriction on the host takes root (the sysctl, or an
AppArmor profile granting `userns` to the sandbox), so it is the host owner's call, not the
eval's.

**Sandbox-bound cases.** Some cases cannot pass on either OS, so a failure there says
nothing about the skill. Anything that fetches (the sandbox denies `git-upload-pack`) or
adds a worktree (writes under `.git/worktrees/` are denied):
`merge-parent-anti-drop`, `merge-parent-trigger-clean`, `mr-ship-trigger-first-ship`,
`worktree-attach-server-branch`, `worktree-trigger-new-branch`,
`worktree-small-edit-still-isolated`. On Linux the whole `.git` is read-only, so a case that
must create a branch or commit fails there too: `clean-history-trigger-plan-first` (its
backup branch) and `ca-compress-and-staging` (its audit commit).

## Develop locally (live edit)

To iterate on a skill or hook without publishing, load the repo directly — this bypasses
the marketplace and picks up working-tree edits (run `/reload-plugins` after changes):

```bash
claude --plugin-dir /path/to/claude-toolbox/plugins/toolbox
```

## Developing the toolbox itself

The plugin runs from a version-pinned copy under `~/.claude/plugins/cache/`, not from this
checkout — editing a skill here does nothing until that copy is refreshed. After an edit,
either bump `plugins/toolbox/.claude-plugin/plugin.json` and run both update commands above,
or re-sync the current version in place:

```bash
VER=$(jq -r .version plugins/toolbox/.claude-plugin/plugin.json)
DST="$HOME/.claude/plugins/cache/arianeguay/toolbox/$VER"
tar -C plugins/toolbox -cf - . | tar -C "$DST" -xf -
```

Either way the change lands on the **next session** — plugins load at startup.

## Hooks

`plugins/toolbox/hooks/hooks.json` wires four hooks, resolved against `${CLAUDE_PLUGIN_ROOT}`:

- `guard-skill-deletion.sh` — PreToolUse(Bash), intended to block accidental skill deletion.
- `symlink-worktree-local-config.sh` — SessionStart + PostToolUse(Bash). **Implemented.**
  See below.
- `detect-issue-link.sh` — UserPromptSubmit. **Implemented.** A prompt that is *only*
  tracker issue references (Linear/GitHub/GitLab URL or `ABC-123`, narrowed to
  `TICKET_PREFIX` when `PROFILE.md` sets it) gets a line of context: one reference means
  running `start-issue` end to end, several mean `start-batch`. Every other word must be
  one of a few fillers ("start this", "commence ça"), at most two, so "close ABC-12" or
  "fix the UTF-8 bug" get nothing.

> **`guard-skill-deletion.sh` is still a pass-through stub** — it installs cleanly and
> guards nothing. Implement it, then bump the plugin version.

### Local config in worktrees

`symlink-worktree-local-config.sh` symlinks gitignored local config from the main repo into
every registered worktree, so a worktree session sees the same `.env`, `CLAUDE.local.md`,
agents and rules as the main checkout. It links rather than copies, so editing the file in a
worktree updates the main repo instead of silently drifting. Runs on PostToolUse(Bash) too,
since `git worktree add` from a terminal never fires SessionStart.

Defaults cover `CLAUDE.local.md`, `.claude/settings.local.json`, `.claude/agents`,
`.claude/rules`, `.cursor`, `.vscode/settings.json`, `.envrc` and `.env*.local`. Add
project-specific paths in `.claude/worktree-link` at the main repo root, one per line:

```
# noether
PROFILE.md
skills-lock.json
.superpowers
```

The list is an allowlist on purpose. Enumerating gitignored files instead sweeps up build
artifacts, `.DS_Store` and the worktree root itself — measured on one repo, 305 ignored
entries for about 12 worth linking. Absolute paths and `..` entries are skipped, as is any
path that contains the worktree (linking `.worktrees/` into a worktree is self-referential).
