---
name: start-batch
description: Take several tracker issues from "link pasted" to "shipped" — a list of keys, a project, a milestone or an epic — capped per run; enumerates the open issues, orders them by what their verification costs, groups the ones that can share a PR, runs each group through start-issue, sequences the merges, and closes with one adhd-summary for the set. Use when the user passes more than one issue key, drops a milestone/project/epic link, or says "do every open task in this milestone", "clear this milestone", "fais tout le milestone", "fais ces issues". Do NOT use for a single issue (that's `start-issue`) or to plan a batch without building it.
user-invocable: true
metadata:
  toolbox-tested-with: "claude-opus-5-5"
  toolbox-tested-on: "pending"
---

# Start batch

`start-issue` for one ticket, N times, plus the five things that only exist when the
tickets are a *set*: what order they run in, what starts in the background first, which
of them share a PR, what order they merge in, and one summary at the end instead of N.

**Principle:** a batch, not a queue. The cheap issues are the deliverable
you can hand back today; the expensive one decides when the batch is done. Those are
different jobs, and running them in list order does neither well.

---

## Step 0 — Resolve the batch and enumerate its open issues

Accept any of:

- **a list of issue keys or links** (`STU-1 STU-2 HOM-3`): read each one, skip none
  silently, and skip the enumeration below;
- **a project**: every open issue in it, all milestones;
- **a milestone**: URL, project URL plus milestone name, or a bare name;
- **an epic** (parent issue) link, whose open children are the batch.

Pick the adapter from `../start-issue/trackers/<TRACKER>.md` — everything about reading an
issue, naming a branch and moving state lives there and is not repeated here. The one
query this skill adds is enumeration:

| Tracker | Enumerate the open issues |
| -- | -- |
| Project, Linear | `list_issues` with `project:` + `state:` per open type, no milestone filter |
| Linear | `list_issues` with `project:` + `state:` per open type, then filter on `projectMilestone.name` client-side. **There is no milestone filter and results paginate** — a single unfiltered call silently returns the first page and looks complete. |
| Epic, Linear | `list_issues` with `parentId: <epic key>` once per open state (`backlog`, `unstarted`, `started`), concatenated. Children in `completed`/`canceled` are not open. |
| Epic, GitHub | the issue's sub-issues, else the issues in its tasklist: `gh issue view <n> --json body`, then read each linked issue's state |
| Epic, GitLab | `glab issue list` on the epic's child issues, `--state opened` |
| GitHub | `gh issue list --milestone "<name>" --state open --json number,title,labels,url` |
| GitLab | `glab issue list --milestone "<name>" --state opened` |

**Enumerate by state, not by scrolling.** Ask for each open state the tracker has
(`backlog`, `unstarted`, `started`) and concatenate. A milestone read off one page of a
mixed list is how an issue gets left behind, and nothing later notices.

Print the list before touching anything: key, title, estimate, labels, priority. If it is
empty, say so and stop — do not go looking for adjacent work.

**Cap the run: at most 15 estimate points and at most 10 issues.** Points bound the real
cost (session context, wall clock, PRs to merge); the count bounds the PRs the user merges
by hand and the summary they read, even when every issue is a 1. An issue with no estimate
counts as 3. The cap counts whole Step 2 groups: group the entire list first, then take
groups in Step 1 order until the next one would cross a cap. A single group over the cap
runs alone. Over either cap, do not refuse: print the rest as **next batch**, grouped the
same way, with the exact invocation to run it (`/toolbox:start-batch <keys>`). Nothing
outside the cap is claimed, moved or branched.

For an epic, also report the children already Done or Canceled (count and keys) and skip
them: they are neither work nor a blocker.

**Merged is not deployed.** For each issue whose linked PR is already merged, read the PR
body for a manual deploy section (or the repo's equivalent convention). If there is one,
probe the artifact it names on its target (unit installed, package present, file in place)
before classifying the issue. Merged but not deployed lists apart, as **needs deploy**, with
the deploy block handed to the user up front: it is usually the cheapest work in the batch
and the precondition for its proof. Observed 2026-10-02: three issues sat In Review two days
after their `ops` PRs merged, while no timer was installed on apollon and
`unattended-upgrades` was missing on hades. Each PR's sudo deploy section had never been run.

**Check that no other live session holds a key.** Before claiming any issue, look for a
worktree or branch already carrying its key (`git worktree list`, `git branch -r`), then call
`ListAgents` and, for each peer session that is busy or waiting on the same repo, ask through
`toolbox:message-other-session` whether it holds any of the enumerated keys. Skip every key a
peer claims and mark it *held by <session>* in the Step 1 table. Observed 2026-09-29: two
sessions ran this skill on overlapping sets twelve minutes apart; the second one's subagents
wrote into the first one's worktree and opened PRs on its unpushed commits. It surfaced only
because a file about to be edited had an mtime 14 seconds old.

**When `ListAgents` lists too many sessions to ask, find the holder by key instead.** For each
key, search the session transcripts for it (`search_session_transcripts`), then read each hit
with `get_session`: `isRunning` and `lastActivityAt`. Compare those with the mtimes of the
worktree's uncommitted files. A session that is not running, and whose last activity sits
minutes after the last edit, left the work behind: take the worktree over and finish it
rather than starting the issue fresh. Observed 2026-11-20 with 283 peers listed: HOM-1562's
worktree held 9 uncommitted files edited at 13:34 to 13:36, and its session was last active
at 13:41 the day before, not running.

## Step 1 — Order them, on stated criteria

Never "I'll start with the easy one". Score each issue on three axes the user can check:

| Axis | Cheap end | Expensive end |
| -- | -- | -- |
| **Verification cost** | a test run, a lint, a local replay | a paid live run, a real API call, a human read |
| **Wall clock** | minutes | hours, unattended |
| **Blast radius** | one module | shared files every sibling also edits |

Two rules fall out, and they pull in opposite directions on purpose:

1. **Deliver cheap-and-verifiable first.** They are done and mergeable while the rest is
   still running, so a session that gets interrupted has still shipped something.
2. **Launch the longest unattended run as early as it can start.** It is the critical
   path; every minute it is not running is a minute added to the end of the batch.

So the shape of a good batch is: *start the long paid run in the background, then build the
cheap issues while it burns.* Say the order and the criterion that produced it, in a table,
before starting. Step 0's **needs deploy** issues head that table.

**Dependencies outrank cost.** If one issue's answer changes another's scope, the answer
comes first even if it is the expensive one — and say so, because it means the cheap work
waits. A `blockedBy` link orders the whole batch, so test its stated reason before ordering on
it (start-issue Step 1): one false relation freezes every issue downstream of it.

**A blocker that already has an open PR does not stop the issue behind it.** Inside a batch, a
`blockedBy` whose blocker is In Review (its PR open, not merged) lets the dependent start: cut
its worktree from the blocker's branch and open its PR against the trunk (on GitLab, against the
blocker's branch), as start-issue Step 2 describes for an unmerged premise. Two blockers: cut from one, merge the other in. Stopping to
wait for each merge turns a chain of three issues into three round trips with the user. The PR
says what it is stacked on, and the Step 4 merge order puts the base first. Only a blocker with no PR yet, or one whose approach is still undecided, holds
the issue back. Observed 2026-11-13 on the Mile-End parking batch (HOM-1383 to HOM-1389): HOM-1386
waited for the merge of HOM-1383 and HOM-1384, then HOM-1387 and HOM-1388 waited for HOM-1386,
while HOM-1388 stacked on an open PR without trouble.

## Step 2 — Consolidate into as few PRs as the batch allows

**If issues can share one PR, they do.** Each PR costs the reviewer a context switch, a
pipeline and a merge, and costs the batch a rebase in Step 4. One issue stays one shippable
change in the tracker; the PR is only how it reaches review.

Group the whole list Step 0 enumerated, before its cap trims it, so the cap never cuts a
group in half.

**Drop duplicates before grouping.** Two issues that ask for the same end state, or one
whose premise a sibling removed (the tooling it extends was deleted, a sibling's cases
already cover it), are one piece of work. Name the pair and the overlap, and ask before
closing the extra one as a duplicate: it is a tracker change the user signs off on.
Observed 2026-12-01: in a 14-issue batch, one ticket asked to add real user input to an
eval bench another ticket had since removed, while a sibling already listed twelve such
inputs as its test cases.

**An issue that spans several repos is one group with one PR per repo.** The PRs merge
together, and the group runs before any issue in the batch that builds on what it changes:
a rename lands before the screen that would otherwise ship on the old name.

Issues share a PR when all of these hold:

- same repo and same trunk;
- same area: one title names them all (`Rulebook tweaks`), one reviewer reads them in one sitting;
- each is simple under start-issue Step 4;
- they ship together: no separate release, deploy or customer timing, no flag on one only;
- their proof is alike: none waits on a long run, a calendar gate or a manual step the others
  do not need, and each one's link type is Resolves.

An issue keeps its own PR when any of these hold:

- someone may want to revert it alone: a migration, a contract change, a behaviour change a
  user will notice on the golden path;
- it is complex under start-issue Step 4;
- its link type is Contributes (it stays open after the merge);
- it is the batch's CI or tooling change (Step 4 merges it first, alone).

Two issues that edit the same paragraph of a file are one change filed twice: same PR,
whatever the list above says.

The same holds for two issues that regenerate the same build artifact (a 3D model, a
bundle, a generated binary). Two versions of a binary cannot be merged, only rebuilt, so
the second PR to merge has to run the whole build again. Put them in one PR. If the cap
splits them across batches, cut the later issue's branch from the first PR's branch.
Observed 2026-11-29: four clip issues all rebuilt the same five character models. Two
shipped in one PR, and the other two were left to stack on it.

A shared PR is built like this:

- **Branch and worktree:** the tracker's branch name for the group's first issue, in Step 1 order.
- **Commits:** one per issue, each prefixed with its own key, so the history reads per issue
  and one can still be reverted alone.
- **Body:** one link line per issue (`Fixes A`, `Fixes B`), each closing its own issue at
  merge, then one short "to check" per issue.
- **Title:** names the group (`Rulebook tweaks: quotes, strike-through, run times`), no key.
- **Tracker:** every issue of the group moves to In Progress and to review together, each
  linked to the same PR.

State the grouping once, as one table for the whole list: PR, repo, issues, points, the
criterion that put them together, and what it waits on (a blocker's open PR, another
group). Groups past the cap stay in the table, marked **next batch**. Do not re-litigate
it later. Observed 2026-11-27: a batch of four 1-point UI fixes in one feature, one file
each, went out as four PRs; the lead reviewer asked for them as one "tweaks" PR.

**Same helper change on several branches: make it byte-identical.** Siblings built in
parallel often need the same small change to a shared helper, and each makes its own
version. Two versions of one change conflict at merge, however close they are. Before the
merges, diff the helper across the branches and rewrite each into one identical hunk, folded
into the commit that introduced it. Identical hunks rebase cleanly. Observed 2026-11-03 in
care-orchestration-demo: two of four sibling branches widened `restGet` to take arrays, one
with `string[]` and the other with `number[]`.

## Step 3 — Run each group through `start-issue`

Invoke `toolbox:start-issue` per Step 2 group, in the Step 1 order. It owns the worktree,
the state transitions, the build and the PR. A group of several issues runs it once: its
worktree and PR are the group's, its build commits one issue at a time, and its state
transitions apply to every issue in the group. Batch-level additions:

- **The worktrees are siblings and the session is not in any of them.** Address every one
  explicitly (`git -C <wt>`, `make -C <wt>`, absolute paths). With several open at once,
  a bare `git` command is a coin flip.
- **Do not wait on the long run.** Its worktree exists and its measurement is burning;
  come back to write it up when it lands.
- **A follow-up sent to a subagent whose PR is open starts with the PR's live state.** The
  user merges batch PRs as they open, so the brief says: run `gh pr view <n> --json state`
  first, and if it is merged, cut a new branch from the trunk and open a new PR. Observed
  2026-11-13 on family-timeline: #454 and #456 merged before their follow-ups arrived.
- **A subagent stops its own dev server before the full test run.** A test that starts
  its own server fails on the lock the agent's render server still holds, and reads like a
  regression. Observed 2026-11-13: two agents failed `scope-leak.e2e` this way.

## Step 4 — Sequence the merges

Merging N sibling PRs is not N merges. They branched from the same commit, so every one
after the first is behind.

**Merge the batch's own CI and tooling PRs first.** If one of the issues added a workflow, a
lint gate or a test runner, it is worth nothing to the siblings that merged before it. Land
it first and every remaining PR in the batch gets rebased onto it, so each one is actually
checked rather than merged on a promise. Observed 2026-09-10: the CI PR merged first went
red on its own next sibling and caught an undeclared test dependency that had been invisible
on the host for months. Merged last, it would have checked nothing in the batch it shipped
with.

This reorders Step 1's output on purpose, and it is the one reason to. Say so when you do it.

**Print the plan, act per PR on a yes.** Print the merge order and, under each PR, the commands
this step would run for it (rebase, force-push, merge, reset, worktree and branch delete), then
stop. Run a PR's commands only after the user's yes for that PR; a yes never carries to the next.

For each PR after the first, in order:

```bash
git -C <wt> fetch -q origin
REMOTE=$(git -C <wt> rev-parse origin/<branch>)
git -C <wt> log --oneline "HEAD..$REMOTE"          # before the rebase; not empty = foreign commits
git -C <wt> rebase origin/<default>
<the project's test command, in that worktree>     # the rebase is a merge; prove it
git -C <wt> push --force-with-lease=<branch>:"$REMOTE"
```

then wait for the check to go green before merging it. Rebasing all of them up front does
not work — each merge moves the base again.

**A fetch disarms a bare `--force-with-lease`.** The lease compares the remote with
`origin/<branch>`, and the fetch has just moved that ref onto whatever is there, so the push
overwrites it. Pin the lease to the head you read, and read the foreign commits before the
rebase, while `HEAD` is still what you last pushed. For a merge, `git show --remerge-diff
--format= <sha>` prints nothing when it only brought the trunk in, which the rebase covers. Any
other change gets cherry-picked onto the branch first. A push refused with `stale info` means
someone pushed after your read: start this block over. Observed 2026-11-03: a force-push
overwrote a "Merge branch 'main'" commit someone else had put on a batch PR. The tree came out
identical, but only by luck. Reproduced on a bare repo: the bare lease dropped a unique commit
with exit 0, the pinned one refused it.

**A refused force-push means merge, not retry.** Where the permission layer denies every
force-push, the branch's own included, put the rebased branch back on its pushed head
(`git -C <wt> reset --hard origin/<branch>`), merge the trunk into it, run the same tests, and
push plainly. The PR squash-merges the same either way. Observed 2026-11-10 on family-timeline:
the pinned-lease push above was denied, and the merge commit landed with 443 tests green.

**Prove the rebase, do not assume it.** Two changes that both apply cleanly can still
disagree; the test run after the rebase is the only thing that says otherwise.

**No required checks means no wait.** On a repo that requires none (a private repo on a free
plan cannot), `gh pr merge`, `--auto` included, merges at once while the check is still queued.
Wait on the branch's run with `gh run watch <id> --exit-status` first. Observed 2026-11-10 on
family-timeline: a batch PR merged before its CI run had started.

**A merge queue does the rebase and the test for you.** When the trunk has one, `gh pr merge
--squash` is refused (`The merge strategy for main is set by the merge queue`), and a bare
`gh pr merge` on a PR whose checks are still running does nothing and prints nothing. Use
`gh pr merge <n> --auto`: the PR enters the queue once its checks pass, and the queue tests it
on top of every entry ahead of it. Rebase by hand only on a textual conflict, which you can
see before enqueueing without touching a worktree:

```bash
git merge-tree --write-tree --name-only origin/<default> origin/<branch>   # exit 1 = conflict
```

Observed 2026-10-07 on wiki-creator: four sibling PRs went through the queue with no manual
rebase; the two that shared a file conflicted and needed one rebase each.

**A rebase that empties the branch reports success twice.** If the PR was already merged —
by the user, or by a squash you did not perform — the rebase finds its commit already
upstream, drops it, and leaves the branch pointing at the trunk. The push that follows then
says `Everything up-to-date`, which reads like "nothing to do" rather than "there was nothing
left". Neither message says the branch is now empty. Check what the rebase actually kept
before pushing, and never let `-q` and `&&` swallow the answer:

```bash
git -C <wt> log --oneline origin/<default>..HEAD    # empty = your commits are already in
```

Measured 2026-09-10: two PRs in a batch had been merged by the user mid-run. Their rebases
became no-ops, the force-push moved the branch to the trunk's tip, and `gh pr view` kept
reporting the old head — three signals agreeing on a state that was not the one in front of
me. The trunk content check below is what settled it, as always.

**Prove the merge too.** This is the one place in the toolbox that observes a merge, so it
owns the assertion — run the check in `../start-issue/trunk.md` after each merge, before
moving on to the next:

```bash
git -C <wt> fetch -q origin
CHANGED=$(git -C <wt> diff --name-only "$(git -C <wt> merge-base origin/<default> HEAD)" HEAD)
git -C <wt> diff --quiet origin/<default> HEAD -- $CHANGED     # exit 0 = the trunk has it
```

**The content form first, never alone.** A batch does not tell you how each PR was merged,
and a squash writes a *new* commit, so the branch's commits are never ancestors of the trunk
and the ancestry check fails on work that landed perfectly. Measured 2026-09-20 on a
squash-merging repo: the merged PR's commit was not an ancestor of the trunk while its file
sat on that trunk byte-identical.

But a batch is also exactly the case where the content form fails on its own: siblings edit
the same file in different sections, the trunk's copy then holds every sibling's change, and
it differs from each branch taken alone. So a failed content diff is not yet a drop. Before
reporting one, run the two fallbacks in `trunk.md`, in this order:

1. `--is-ancestor` — exact for a merge commit or a fast-forward.
2. The added-lines check, on each file the content diff flagged — answers a squash and a
   sibling edit alike. Only a line truly missing from the trunk reports a drop.

Observed 2026-10-04 in the M12 batch: two PRs edited different sections of one `SKILL.md`,
both merged by merge commit, and the content form reported both missing. Ancestry and the
added lines each said both had landed.

A PR reporting `MERGED` merged into *its base*, which in a batch is not always the trunk.
Failing it stops the sequence — the next rebase would be onto a trunk that is missing the
work you just merged, and the drop would look like a clean rebase. The recovery is in
`trunk.md`; it is a cherry-pick onto the trunk, never a force-push of the merged branch.

Delete the worktree before the branch — `git branch -D` refuses a branch a worktree holds,
and the error arrives after the merge has already happened, which reads like a failed merge.

## Step 5 — Close the set

Move every issue to its done state — **only the ones Step 4 saw land on the trunk.** An
issue whose commits are not on the trunk is not done however its PR reads; leave it where
it is, name it in the summary, and carry the recovery there.

The reverse happens too. A PR linked as Resolves closes its issue at merge, through the
tracker integration, whether its proof exists or not. Re-read every issue's state after the
merges: one the integration closed while its proof is still pending goes back to its review
state, its due date left as the not-before date. Observed 2026-09-15: two M6 issues went to
Done at merge, days before the cron runs that were their proof.

The same re-read catches the opposite drift. A Contributes-linked issue can be pulled back to
In Progress by the integration's own PR events, a force-pushed rebase or the merge itself,
after you set its review state. Put it back and read it once more. Observed 2026-09-22:
STU-1572 sat In Review, its PR was rebased, force-pushed and merged, and the issue read In
Progress with its proof still pending.

A Contributes link does not protect an issue from closing either. Observed 2026-11-02: STU-2014,
linked as Contributes, went to Done when its kernel PR merged, while the deployment PR its
proof depended on was still open. Read every issue's state after each merge, Contributes
links included, and reopen any that closed ahead of its proof.

An epic link adds one rule: move the epic itself to Done only after every child is Done
(the ones skipped in Step 0 included). While one child is still In Review, the epic stays open.

Then run `toolbox:adhd-summary` **once for the batch**, not once per issue. The verdict the user needs is about the batch: what
merged, what still needs them, what got filed.

If anything was left undone, say which and why, in the summary — a batch reported as
finished with one issue quietly still open is the failure this skill exists to prevent.

---

## Long unattended runs

The expensive issue is usually a paid measurement, and it is where a batch dies. Seven things,
all of them learned the hard way:

- **Detach it from the session.** `setsid nohup <cmd> > <log> 2>&1 < /dev/null &`. A
  backgrounded job that the session owns dies with the session, hours in, having written
  nothing.
- **Smoke it small first.** One item, one repeat, output to a throwaway path. An invocation
  error found in 3 minutes beats one found in 3 hours.
- **Send it to a fresh output path** when a resumable trace exists beside the old one.
  A harness that reuses "runs already paid for" will happily reuse the runs you are
  re-measuring *because* they are suspect.
- **Keep the machine awake**, and check the wall power, not just the setting:
  ```bash
  systemd-inhibit --what=idle:sleep:handle-lid-switch:handle-suspend-key \
    --who=<job> --why=<reason> --mode=block \
    bash -c 'while pgrep -f <job-pattern> >/dev/null; do sleep 60; done'
  ```
  Run it detached; it releases itself when the job exits. It does not cover a flat
  battery — read `/sys/class/power_supply/A*/online` and say so out loud.
- **Write what a run produces somewhere a reboot keeps.** Logs, traces and results go to
  a home directory or the repo's results folder, never `/tmp` or the session scratchpad,
  which a reboot empties. On a machine that may not last the night, push each branch the
  moment it is committed rather than at the end. Measured 2026-09-28: a laptop on battery
  died mid-batch, a finished smoke's result in the scratchpad went with it and had to be
  rerun, and two committed branches sat unpushed until morning; the burn-in running
  detached on another host lost nothing because it wrote under its home directory.
- **A rate measured across a sleep is not a rate.** Mark the count and the clock at a known
  awake moment and re-derive; an estimate taken across a suspend was 3x pessimistic in the
  session this was written from.
- **Never let a waiter match itself.** `pgrep -f "foo.py"` inside a shell whose own command
  line contains `foo.py` matches that shell, so the loop waits forever and the chained work
  never starts. Match on a marker file the job writes, or on a pattern that cannot appear in
  the waiter. `pkill -f` has the same trap and kills the caller.
- **Never wait on a remote job through the ssh that started it.** The job can finish on the
  host while that ssh never returns, and a hung call reads exactly like a slow job. Start it
  with `ssh -n host 'setsid nohup <cmd> > <log> 2>&1 < /dev/null; touch <dir>/DONE'` and
  poll for the marker with short, separate ssh calls. Measured 2026-10-12: a 10-minute
  baseline finished at 11:10 and was only noticed at 12:22, because the waiting ssh hung.

## Traps

- **`cd` persists between calls.** A compound `cd X && ...` leaves the shell in `X` for
  every later call, so the next edit lands in the wrong checkout. It fails loudly when a
  string does not match, and silently when it does. Use absolute paths.
- **The main checkout is usually behind.** Branch worktrees off `origin/<default>` after a
  fetch, never off the local branch.
- **Parallel subagents must never `git stash`.** The stash list belongs to the repository,
  not the worktree, so one agent's `stash pop` applies another agent's changes. Tell every
  subagent to take a baseline with `git diff > file` and `git apply`, or a throwaway
  worktree. Observed 2026-10-07: two agents stashed at the same moment, each popped the
  other's work into its own worktree, and one had to rebuild both from saved diffs.
- **An issue's own label can be wrong, and measuring it is part of the work.** One issue in
  the source session was filed `local` pending a question its own description posed; the
  answer was in the code, and it shipped as `web`. Backfill the label when the answer lands.
- **A measurement that holds is a result.** Re-running something to check it was not
  contaminated and finding the same number is the finding, not a wasted run. Record both
  readings; do not overwrite the old one.
