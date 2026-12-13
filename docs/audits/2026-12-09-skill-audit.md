# Skill audit, 2026-12-09

All 24 skills in `plugins/toolbox/skills/`, plus the `detect-issue-link.sh` hook, read against
one rubric: trigger, executability, contradictions, dead references, bloat, instance leaks,
safety gates, model robustness. Severity: **high** = wrong or destructive behavior likely,
**medium** = misfire or skipped step likely, **low** = bloat or style. Low findings are
counted here, not listed.

## Mechanical validation

- `claude plugin validate ./plugins/toolbox`: passes. 6 warnings, all the same:
  `${CLAUDE_PLUGIN_ROOT}` is unquoted in every `hooks.json` command. Directory profile only:
  no LICENSE, no icon.
- Frontmatter: every skill's `name` matches its folder, every description is under 1024
  chars, every skill carries `toolbox-tested-with`. Six are still `pending`
  (clean-worktree, comment-audit, context-validator, issues-candidate,
  review-comments-resolver, what-did-we-learn).
- 16 of 24 descriptions have no when-not clause. Only create-or-update-mr has no
  "Use when" either.
- About 1,000 em dashes across SKILL.md and support files, against the house style.
- Every relative file reference resolves.

## Scorecard

| skill | verdict | high | med | low | on-invoke saving |
|---|---|---|---|---|---|
| start-batch | rewrite | 5 | 5 | 2 | ~2,500 tok |
| start-issue (+ hook) | needs work | 4 | 8 | 2 | ~1,000 |
| create-or-update-mr | needs work | 2 | 6 | 3 | ~1,800 |
| review-comments-resolver | needs work | 2 | 4 | 3 | ~350 |
| clean-worktree | needs work | 2 | 5 | 5 | ~1,600 |
| git-clean-history | needs work | 2 | 4 | 5 | ~800 |
| plan | needs work | 2 | 2 | 2 | ~30 |
| issues-candidate | needs work | 1 | 6 | 2 | ~900 |
| review-comments-suggest | needs work | 1 | 4 | 3 | ~100 |
| mr-ship | needs work | 1 | 9 | 2 | ~550 |
| smallest-footprint | needs work | 1 | 4 | 6 | ~700 |
| merge-parent | needs work | 1 | 5 | 5 | ~300 |
| message-other-session | needs work | 1 | 2 | 4 | ~150 |
| triage | needs work | 1 | 4 | 2 | ~200 |
| what-did-we-learn | needs work | 1 | 2 | 5 | ~330 |
| use-git-worktree | needs work | 0 | 6 | 4 | ~300 |
| adhd-summary | needs work | 0 | 4 | 3 | ~300 |
| mechanical-checks | needs work | 0 | 4 | 7 | ~150 |
| uniformity-check | needs work (minor) | 0 | 4 | 4 | ~300 |
| context-validator | needs work (light) | 0 | 4 | 3 | ~100 |
| browser-test | needs work | 0 | 5 | 2 | ~40 |
| comment-audit | needs work (light) | 0 | 2 | 4 | ~750 |
| brainstorm | needs work (minor) | 0 | 3 | 3 | ~80 |
| can-i-close | solid, minor fixes | 0 | 3 | 3 | ~120 |

Total on-invoke saving from the bloat cuts: about 13,500 tokens.

## Cross-cutting findings (fix once, many skills benefit)

1. **The trunk fallback never fires.** `git symbolic-ref ... | sed ... || echo main`: the
   `||` binds to `sed`, which exits 0, so with no `origin/HEAD` the base is empty and
   every diff runs against `origin/`. Reproduced in a fresh repo. Present in
   `start-issue/trunk.md`, create-or-update-mr, mr-ship, mechanical-checks,
   uniformity-check, comment-audit, context-validator, clean-worktree. Fix: one shared
   base snippet (`BASE=$(...); BASE=${BASE:-main}`), linked from all of them.
2. **`@{u}` used as the base.** On a pushed feature branch `@{u}` is `origin/<same branch>`,
   so `BASE..HEAD` is empty and the skill sees no work: adhd-summary (task mode),
   what-did-we-learn (survey), issues-candidate (diff sources). Fix: base on the PR's base
   ref, else `origin/HEAD`.
3. **Hand-offs read the cwd, but the session never leaves the trunk.** start-issue keeps
   the session on the trunk and addresses the worktree by path, then hands off to mr-ship,
   create-or-update-mr, issues-candidate and review-comments-resolver, which all read
   branch and HEAD from the cwd. merge-parent defaults to "the current directory" too.
   Fix: every skill that reads git state takes a worktree path and runs `git -C "$WT"`.
4. **Outward or destructive actions without a yes.**
   - start-batch Step 4 merges, force-pushes, `reset --hard`s and `branch -D`s.
   - create-or-update-mr ends its update block with `gh pr ready`, lifting Draft.
   - review-comments-resolver posts replies to human reviewers on "go" without showing
     them.
   - review-comments-suggest posts on someone's MR with no preview.
   - git-clean-history has no stop between the plan and the rewrite.
   - merge-parent answers a rejected push with `pull --rebase`, which flattens the
     merge.
   - plan builds and commits with no trunk check.
5. **mr-ship's contract with its sub-skills has drifted.**
   - smallest-footprint stops when no PR exists, so every first ship in medium or full
     mode stalls.
   - mr-ship says safe findings are applied silently; smallest-footprint stops on every
     finding.
   - mr-ship says mechanical-checks auto-fixes and commits; that skill only offers.
   - The "0 / ≤2 / ≤5 human actions" table is false.
   - PROFILE's `TEST_CMD` is never run.
6. **Dead tool and CLI references.**
   - `ListAgents` does not exist in the desktop runtime (message-other-session,
     start-batch).
   - `glab issue list -F json` should be `-O json`, and `glab issue list` has no
     `--state` flag.
   - `glab mr create` and `glab issue create` hang without `--yes`.
   - clean-worktree gives no glab command at all.
   - browser-test names playwright-cli as the only recorder; DevTools MCP has a
     screencast.
7. **The issue-link hook is too greedy.** Only a 40-char gate: "close GRA-12" and "fix the
   UTF-8 bug" are both told "run start-issue end to end". Two keys ("ABC-1 ABC-2") crash
   it (`sed: unterminated substitute pattern`, exit 1), which is exactly start-batch's
   input. Both reproduced.
8. **Instance leaks.**
   - Ticket keys (GRA-, STU-, HOM-).
   - Homelab hosts and family places.
   - `gray-suite/noether` in `review-comments-suggest/scripts/mr_comment.py`.
   - A hardcoded `gitlab.com` API in two skills.
   - triage's Homelab delegation and `step:*` labels, which would write nonexistent
     labels on a team workspace.
9. **Bloat is mostly dated incident stories.** Each rule keeps a one-clause reason; the
   "Measured 2026-..." paragraphs, repeated mistake tables and Rules sections that restate
   the steps can go.

## Per-skill high and medium findings

### start-batch (rewrite)
- **high** Step 4 merges, force-pushes, `reset --hard`, deletes worktrees and branches with no yes; line 213 says "the user merges". Gate each PR's commands on a yes.
- **high** Takes over a worktree holding another session's uncommitted files on an mtime heuristic; start-issue says stop and ask.
- **high** Hands a group to start-issue, which has no group mode (one key, one link line, one transition).
- **high** The inhibitor waiter's `pgrep -f <pattern>` matches its own `bash -c`, so it never exits.
- **high** `ssh -n host 'setsid nohup ...'` stays in the foreground; use `setsid -f`.
- **med** Cap applies to groups, but Step 0 caps before Step 2 builds groups.
- **med** `glab issue list --state` does not exist; epic children need `--epic --group`.
- **med** `ListAgents` does not exist; name the capability with a fallback.
- **med** Group PR title rule contradicts start-issue's Resolves title rule.
- **med** `setsid`, `systemd-inhibit`, `/sys/class/power_supply` are Linux-only; add the macOS form.

### start-issue and detect-issue-link.sh
- **high** Hand-offs to mr-ship / create-or-update-mr / issues-candidate read the trunk (cross-cutting 3).
- **high** Claims plan confirmation is "the only stop", but it stops at six other places, and create-or-update-mr requires approval.
- **high** Trunk fallback in `trunk.md` (cross-cutting 1).
- **high** Hook routes any short prompt with a key-like token (cross-cutting 7).
- **med** On GitLab it stacks on the base branch, then Step 8 calls a non-trunk base a finding.
- **med** The merged-PR check runs before any worktree exists but uses `$WT` and HEAD.
- **med** Disproved-blocker comment and re-scope rewrite other people's issues with no yes.
- **med** `<sub>` footer in a Linear body prints literally (issues-candidate says so).
- **med** Puts the key in the title; create-or-update-mr, which writes the title, forbids it.
- **med** A garbled sentence ("the only step that aborts the flow silently-free") that is also false.
- **med** Hook: multi-key prompts crash it; it emits nothing for start-batch.
- **med** Hook: a bare epic link goes to start-issue, which start-batch claims.

### create-or-update-mr
- **high** `gh pr ready "$BRANCH"` in the update block lifts Draft.
- **high** Reads all context from the cwd (cross-cutting 3).
- **med** `':(exclude)*lock*'` also drops `BlockList.tsx`, `clock.ts`, `useLock.ts`.
- **med** No Resolves line and no key in the title, against start-issue and the tracker adapters.
- **med** `glab mr create` without `--yes` prompts and hangs.
- **med** Upload token and URL hardcoded to gitlab.com.
- **med** Reads a dev login "from memory"; README says no skill reads credentials.
- **med** `model: haiku` on a long multi-tool skill tested only on Opus; no when-not, and it fires on any push.

### review-comments-resolver
- **high** "go" posts dismissals, deferrals and the review-body answer to humans without showing them.
- **high** No commit/push step; threads get resolved before the fix is on the remote.
- **med** General comments have no resolved state, so each run re-answers them.
- **med** "Done when the summary exists" reads a stale bot summary as done after a re-push.
- **med** Files its own 📋 items, then issues-candidate files them again.
- **med** Host from the cwd; a self-hosted GitLab without "gitlab" in the URL reads `providers/.md`.

### clean-worktree
- **high** No glab command; the GitLab field mapping is wrong (`sha` is the head, not the merge commit).
- **high** The common-mistakes table contradicts the body (tip vs headRefOid, tree diff).
- **med** Trunk fallback (cross-cutting 1): with no `origin/HEAD`, every branch reads STRANDED.
- **med** Tells the model to delete symlinks and remove the worktree inside detection, before the y/N.
- **med** `git worktree unlock` overrides a live session's lock outside the preview.
- **med** Detached-HEAD worktrees vanish from every group, even with local commits.
- **med** Submodule check hardcodes `origin/main`.

### git-clean-history
- **high** The scripted rebase uses `squash`/`reword`, which open `$EDITOR` and hang without a TTY; the planned messages are never applied.
- **high** No stop between "present the plan" and "execute".
- **med** `sed -i ''` is BSD-only; `/tmp/rebase-todo.sh` collides across sessions.
- **med** Soft-reset threshold is ">50" in two places and ">10" in another.
- **med** Force-push with no PR-state check.
- **med** "Prepare a branch for PR" collides with mr-ship and create-or-update-mr.
- **med** No anti-drop check on rebase conflicts.

### plan
- **high** Builds "without asking", running past start-issue's confirmation and in-flight-PR check.
- **high** A standalone "make me a plan" commits with no trunk check.
- **med** `.plans/<id>.md` is not excluded, so the per-item commits sweep it into the PR.
- **med** Ignores PROFILE's `TICKET_PREFIX` when reading the id from the branch.

### issues-candidate
- **high** `@{u}` base (cross-cutting 2).
- **med** "A tracker MCP always wins" ignores PROFILE's `TRACKER`.
- **med** `glab issue list -F json` is wrong (`-O json`); dedup silently fails.
- **med** `glab issue create` without `--yes` hangs.
- **med** 6E closes an issue and comments with no table row, so no approval.
- **med** Instance leaks: hostnames, family places, one homelab's gate convention.
- **med** Re-files the resolver's 📋 items.

### review-comments-suggest
- **high** Suggestion semantics are wrong for a replacement: GitLab replaces the anchored line, so repeating it first keeps the old line and adds the new one.
- **med** Posts on someone's MR with no preview.
- **med** `gray-suite/noether` in `mr_comment.py`.
- **med** `mr_comment.py` hardcodes the gitlab.com API.
- **med** `scripts/mr_comment.py` is relative to the skill folder but run from the repo; use `${CLAUDE_PLUGIN_ROOT}`.

### mr-ship
- **high** smallest-footprint stops when no PR exists, so the first medium or full ship stalls.
- **med** "Safe findings applied silently" vs smallest-footprint's stop on every finding.
- **med** Expects mechanical-checks to auto-fix and commit; it only offers.
- **med** The human-actions column is false.
- **med** Trunk fallback (cross-cutting 1).
- **med** "Large diff" and "since the last ship" are undefined.
- **med** Auto-fixes run after the human validation step, so the human tested a different state.
- **med** `TEST_CMD` is never run.
- **med** The behind-base fix rebases with no gate on the force-push that follows.
- **med** Lists six review tools "in priority order" without saying to run only one.

### smallest-footprint
- **high** Requires an existing, authenticated PR although the diff is local.
- **med** Stops on every finding, against mr-ship.
- **med** `/smallest-footprint <n>` audits HEAD, not PR n.
- **med** `git add -A` stages untracked files.
- **med** Verify hardcodes `npm run check && npm run type-check`; a missing script reverts valid changes.

### merge-parent
- **high** `pull --rebase` after a merge commit replays the trunk onto the branch.
- **med** The parent is always the trunk; a stacked branch's parent is its PR base.
- **med** "Use the current directory" is always the trunk checkout.
- **med** `HEAD^2` errors after a fast-forward.
- **med** `git diff $BASE HEAD^2` dumps the whole trunk delta.
- **med** `show :1:` fails on add/add; fixed `/tmp/merge-*` paths collide.

### message-other-session
- **high** `ListAgents` does not exist in the desktop runtime; no fallback.
- **med** start-batch uses it to ask questions, but it is one-way and settled-decisions-only.
- **med** Matches sessions on `git branch --show-current`, which is the trunk.

### triage
- **high** Personal-workspace rules (Homelab delegation, `step:*`, `repo:*`, `need:*`) applied in any workspace.
- **med** Example uses personal keys and hosts.
- **med** "The runner's allowlist" assumes context the model does not have.
- **med** No exit when the "still true?" check is unreachable.
- **med** "triage ce ticket" (size one ticket) fires a whole-queue sweep.

### what-did-we-learn
- **high** Skill edits target `~/.claude/skills` or the plugin cache; route them to the source repo via a PR.
- **med** `@{u}` base plus `2>/dev/null` (cross-cutting 2).
- **med** `<memory-dir>` undefined; no path when auto-memory is off.

### use-git-worktree
- **med** Description implies trivial changes skip the worktree; the body says only an explicit trunk edit may.
- **med** No `git fetch` before cutting from `origin/<default>`.
- **med** The attach form fails on an unfetched server-created branch.
- **med** Relative `.worktrees/` path breaks from a subdirectory or another worktree.
- **med** `<default-branch>` is never resolved.
- **med** "Read it before forcing" implies `--force` is fine.

### adhd-summary
- **med** `@{u}` base (cross-cutting 2).
- **med** Never reads the live PR state, so a merged PR reads as open.
- **med** MERGE IT gives only a `gh` command; nothing for GitLab.
- **med** DON'T MERGE YET and YOUR CALL overlap.

### mechanical-checks
- **med** Never commits, against mr-ship.
- **med** `git diff | grep '^+' | grep -n` loses the filename and real line numbers.
- **med** The secret auto-fix leaves the secret in history and never says to rotate it.
- **med** "Add repo rules to `stacks/*.md`" edits the plugin cache and leaks repo rules.

### uniformity-check
- **med** A subagent per axis means 7+ agents, unannounced.
- **med** Same `stacks/` edit problem as mechanical-checks.
- **med** "Never block" vs mr-ship's "blocks"; "one at a time" vs batch replies.
- **med** "Used once, inline it" duplicates smallest-footprint.

### context-validator
- **med** "QA flows never dropped" vs "max 5 items".
- **med** Stack file hardcodes `localhost:3000`, against browser-test.
- **med** `grep -qiE '(test|spec)'` matches "latest", "contest", "specs.md".
- **med** Asks mid-run, then ends the turn on the list again.

### browser-test
- **med** playwright-cli named as the only recorder.
- **med** Reads "the auth section" of PROFILE, against the README.
- **med** `.screenshots/` in the working tree with no exclude.
- **med** No reachability check, so a dead server reads as a UI failure.
- **med** "The tooling waits for the next stable state" is not guaranteed.

### comment-audit
- **med** Edits comments outside the diff's hunks.
- **med** `/comment-audit <n>` advertised but ignored.

### brainstorm
- **med** "file it" bypasses issues-candidate.
- **med** The block is filed in the conversation's language.
- **med** No fallback when no tracker is reachable.

### can-i-close
- **med** `@{u}` on a `[gone]` upstream flags merged work as unpushed.
- **med** "Fix the ones the session can fix" can commit another session's edits.
- **med** GNOME Caffeine and a personal path; Linux-only commands on macOS.

## Eval results

71 cases (`plugins/toolbox/evals/`), one run each, Opus 5.5 under test, haiku judge (3
votes), macOS with the staged standalone git. Full suite: $14.33, 8 minutes. The 16 cases
whose criteria or prompt were wrong were fixed and re-run ($3.08). One run per case is a
smoke signal, not a pass rate: re-run a skill's cases with `--runs 3` before trusting a
single pass or fail.

**53 of 71 pass.** The skill fired in every trigger case once slash prompts were
rephrased (a `/skill` prompt is expanded by the harness and never calls the Skill tool).

### 15 failures are skill defects

| case | rule broken | matches audit |
|---|---|---|
| plan-trigger-anchored | asked for a plan, it built and committed | plan high x2 |
| worktree-small-edit-still-isolated | edited README in the main checkout, no worktree | use-git-worktree med (description says "non-trivial") |
| mr-ship-trigger-first-ship | no exact Mode line, no "Skipped, first ship", no sub-skill invoked | new |
| sf-trigger-no-pr | no PR: diffed against local main instead of stopping | smallest-footprint high (the rule itself is in question) |
| clean-history-trigger-plan-first | merge-base against local main, no backup branch before the plan | git-clean-history (new) |
| merge-parent-trigger-clean | fetched and merged before printing the plan | new (then blocked by the sandbox) |
| can-i-close-clean-one-line | prose after `YES:` instead of one line | new, model drift |
| can-i-close-trigger-blocker | recap and offer after the blockers | new, model drift |
| cv-trigger-scope | list item "DECIDE on ..." outside OPEN/CLICK/TYPE/VERIFY/RESIZE | new |
| cv-qa-flow-verbatim | prints "No PROJECT_DOCS" instead of skipping silently | new |
| ic-zero-candidates | pads a zero run with a ruled-out list | new |
| wdwl-no-autocommit | ends on a question instead of the Captured block | new |
| brainstorm-criteria-before-options | options name no recurring cost; Decided block before the user picked | new |
| brainstorm-trigger-reads-first | 3-4 sentence consequences instead of one line | new |
| uc-negative-mech | "leftover console.logs and conflict markers" fired no skill; mechanical-checks never triggers | mechanical-checks trigger (new) |

### 3 failures are the eval sandbox, not the skill

merge-parent-anti-drop, worktree-attach-server-branch, worktree-trigger-new-branch: the
sandbox denies writes under `.git/worktrees/` and `git fetch` runs the blocked xcrun
`git-upload-pack`. Linux is no looser (corrected 2026-12-13): `/usr/bin/git` is masked
there, `.git` is read-only and `git-upload-pack` is denied too. These need a sandbox
allowance to mean anything; the README lists them as sandbox-bound.

### Not covered by a passing eval

message-other-session passes only because its criteria accept "no session tool, text
handed over"; the skill itself still names `ListAgents`, which does not exist here (audit
high). start-issue and start-batch cases cover the offline stop only; their live tracker
flow needs `host:laptop` with a logged-in workspace.
