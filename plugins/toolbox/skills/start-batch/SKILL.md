---
name: start-batch
description: Take several tracker issues from "link pasted" to "shipped" (a list of keys, a project, a milestone or an epic), capped per run. Enumerates the open issues, orders them by what their verification costs, groups the ones that can share a PR, runs each group through start-issue, sequences the merges on the user's yes, and closes with one adhd-summary for the set. Use when the user passes more than one issue key, drops a milestone/project/epic link, or says "do every open task in this milestone", "clear this milestone", "fais tout le milestone", "fais ces issues". Do NOT use for a single issue (that's `start-issue`) or to plan a batch without building it.
user-invocable: true
metadata:
  toolbox-tested-with: "claude-opus-5-5"
  toolbox-tested-on: "pending"
---

# Start batch

`start-issue` for one ticket, N times, plus what only exists when the tickets are a set:
the order they run in, what starts in the background first, which ones share a PR, the
order they merge in, and one summary at the end instead of N.

**Principle:** a batch, not a queue. The cheap issues are what you hand back today; the
expensive one decides when the batch is done. Running them in list order does neither well.

**Stops:** the Step 0 list when it is empty, a takeover or duplicate close (Steps 0 and 2),
each merge in Step 4, and every stop `start-issue` has for its own group. Everything else
runs without asking.

---

## Step 0: Resolve the batch and enumerate its open issues

Accept any of:

- **a list of issue keys or links** (`ABC-1 ABC-2`): read each one, skip none silently;
- **a project**: every open issue in it, all milestones;
- **a milestone**: URL, project URL plus milestone name, or a bare name;
- **an epic** (parent issue) link, whose open children are the batch.

Pick the adapter from `../start-issue/trackers/<TRACKER>.md`; reading an issue, naming a
branch and moving state live there. This skill adds enumeration:

| Source | Enumerate the open issues |
| -- | -- |
| Project, Linear | `list_issues` with `project:`, once per open state |
| Milestone, Linear | `list_issues` with `project:`, once per open state, then filter on `projectMilestone.name` client-side (no milestone filter exists) |
| Epic, Linear | `list_issues` with `parentId: <epic key>`, once per open state |
| Epic, GitHub | the issue's sub-issues, else its tasklist (`gh issue view <n> --json body`), then each linked issue's state |
| Epic, GitLab | `glab issue list --epic <iid> --group <group> -O json` |
| Milestone, GitHub | `gh issue list --milestone "<name>" --state open --json number,title,labels,url` |
| Milestone, GitLab | `glab issue list --milestone "<name>" -O json` (open is the default) |

**Enumerate by state and page to the end.** Ask once per open state the tracker has
(`backlog`, `unstarted`, `started`) and follow pagination: one unfiltered page looks
complete and silently drops issues.

Print the list before touching anything: key, title, estimate, labels, priority. Empty →
say so and stop. For an epic, also report the children already Done or Canceled (count and
keys) and skip them.

**Merged is not deployed.** For an issue whose linked PR already merged, read the PR body
for a manual deploy section. If there is one, probe the artifact it names on its target
(unit installed, package present, file in place). Merged but not deployed lists apart as
**needs deploy**, with its deploy block handed to the user up front: usually the cheapest
work in the batch and the precondition for its proof.

**Check that no other live session holds a key.** Before claiming an issue:

1. Look for a worktree or branch already carrying its key (`git worktree list`,
   `git branch -r`).
2. List live sessions with whatever session-listing tool this runtime has (`list_sessions`,
   `ListAgents`). For each one busy on the same repo, search its transcript for the keys
   (`search_session_transcripts`) or ask it directly with the runtime's send tool. No
   session tool → say the check covered worktrees and branches only.
3. A key another session holds is skipped and marked *held by <session>* in Step 1.

A worktree with uncommitted work for a key, whose session is not running, may be abandoned
work. Report it (path, files, last edit time, the session's last activity) and take it over
only on the user's yes.

The cap is applied after grouping, at the end of Step 2.

## Step 1: Order them, on stated criteria

Score each issue on three axes the user can check:

| Axis | Cheap end | Expensive end |
| -- | -- | -- |
| **Verification cost** | a test run, a lint, a local replay | a paid live run, a real API call, a human read |
| **Wall clock** | minutes | hours, unattended |
| **Blast radius** | one module | shared files every sibling also edits |

Two rules, pulling in opposite directions on purpose:

1. **Deliver cheap-and-verifiable first.** It is mergeable while the rest still runs, so an
   interrupted session has still shipped something.
2. **Launch the longest unattended run as early as it can start.** It is the critical path.
   Before launching one, read `long-runs.md`.

Print the order and the criterion that produced it as a table before starting. Step 0's
**needs deploy** issues head it.

**Dependencies outrank cost.** If one issue's answer changes another's scope, it goes
first even if expensive; say so. Test a `blockedBy` link's stated reason before ordering on
it (start-issue Step 1): one false relation freezes everything downstream.

**A blocker with an open PR does not hold the issue behind it.** Cut the dependent's
worktree from the blocker's branch and open its PR against the trunk (on GitLab, against
the blocker's branch), as start-issue Step 2 describes. Two blockers: cut from one, merge
the other in. The PR says what it is stacked on, and Step 4 merges the base first. Only a
blocker with no PR yet, or an undecided approach, holds the issue back.

## Step 2: Consolidate into as few PRs as the batch allows, then cap

**If issues can share one PR, they do.** Each PR costs the reviewer a context switch, a
pipeline and a merge. One issue stays one shippable change in the tracker; the PR is only
how it reaches review. Group the whole Step 0 list, before the cap.

**Drop duplicates first.** Two issues that ask for the same end state, or one whose premise
a sibling removed, are one piece of work. Name the pair and the overlap; close the extra one
as a duplicate only on the user's yes.

**An issue that spans several repos is one group with one PR per repo.** They merge
together, before any issue that builds on what they change.

Issues share a PR when all of these hold:

- same repo and same trunk;
- same area: one title names them all, one reviewer reads them in one sitting;
- each is simple under start-issue Step 4;
- they ship together: no separate release, deploy, customer timing or flag;
- their proof is alike and complete at merge: none waits on a long run, a calendar gate or
  a post-merge step, so each will close as Resolves.

An issue keeps its own PR when any of these hold:

- someone may want to revert it alone: a migration, a contract change, a visible behavior
  change on a core flow;
- it is complex under start-issue Step 4;
- its proof needs something after the merge (it will be Contributes);
- it is the batch's CI or tooling change (Step 4 merges it first, alone).

Two issues that edit the same paragraph, or regenerate the same build artifact (a bundle, a
model, a binary), are one change filed twice: same PR. If the cap splits them, cut the later
one's branch from the first one's.

A shared PR is built like this:

- **Branch and worktree:** the tracker's branch name for the group's first issue, in Step 1 order.
- **Commits:** one per issue, each prefixed with its own key, so one can be reverted alone.
- **Body:** one Resolves line per issue (the adapter's wording), then one short "to check" per issue.
- **Title:** names the group (`Rulebook tweaks: quotes, strike-through, run times`), no key.
  This overrides start-issue's key-in-title rule for Resolves.
- **Tracker:** every issue of the group moves to In Progress and to review together, each
  linked to the same PR.

**Same helper change on several branches: make it byte-identical.** Siblings built in
parallel often each change a shared helper their own way, and two versions conflict at
merge. Before the merges, diff the helper across branches and rewrite each into one
identical hunk, folded into the commit that introduced it.

**Cap the run: at most 15 estimate points and at most 10 issues.** An issue with no
estimate counts as 3. Take whole groups in Step 1 order until the next one would cross a
cap; a single group over the cap runs alone. Over either cap, do not refuse: print the rest
under a **next batch** heading, grouped the same way, with the exact invocation
(`/toolbox:start-batch <keys>`). Nothing outside the cap is claimed, moved or branched.

Print one table for the whole list: PR, repo, issues, points, the criterion that grouped
them, what it waits on, and **next batch** for groups past the cap. Do not re-litigate it.

## Step 3: Run each group through `start-issue`

Invoke `toolbox:start-issue` once per Step 2 group, in Step 1 order, and pass the group
explicitly: its keys in order, the branch name, the shared PR title, and one Resolves line
per key. start-issue's **Group input** paragraph (Step 0) says how it runs a group.

- **The worktrees are siblings and the session is in none of them.** Address each one
  explicitly (`git -C <wt>`, `make -C <wt>`, absolute paths).
- **Do not wait on the long run.** Come back to write it up when it lands.
- **A follow-up to a subagent whose PR is open starts with the PR's live state.** Its brief
  says: run `gh pr view <n> --json state` (`glab mr view <n>`) first; if merged, cut a new
  branch from the trunk and open a new PR.
- **Parallel subagents never `git stash`.** The stash belongs to the repository, not the
  worktree, so one agent's `stash pop` applies another's changes. Baseline with
  `git diff > file` and `git apply`, or a throwaway worktree.
- **A subagent stops its own dev server before the full test run**, or a test that starts
  its own server fails on the held port and reads like a regression.

## Step 4: Sequence the merges, on the user's yes

Sibling PRs branched from the same commit, so every one after the first is behind. Print
the merge order and, for each PR, the commands below, then wait. Merge, force-push, reset
or delete a worktree or branch only on the user's yes for that PR ("merge all" covers the
rest of the printed order). If the user prefers to merge by hand, hand over the order and
run only the per-merge checks.

**Merge the batch's own CI and tooling PRs first**, so every remaining PR is rebased onto
them and actually checked. This reorders Step 1 on purpose; say so.

For each PR after the first, in order:

```bash
git -C <wt> fetch -q origin
REMOTE=$(git -C <wt> rev-parse origin/<branch>)
git -C <wt> log --oneline "HEAD..$REMOTE"       # not empty = someone else's commits: stop, show them
git -C <wt> rebase origin/<default>
git -C <wt> log --oneline origin/<default>..HEAD   # empty = already merged: stop, do not push
<the project's test command, in that worktree>  # the rebase is a merge; prove it
git -C <wt> push --force-with-lease=<branch>:"$REMOTE"
```

- **Pin the lease to the head you read.** The fetch moves `origin/<branch>`, so a bare
  `--force-with-lease` overwrites whatever is there. A push refused with `stale info` means
  someone pushed after your read: start the block over.
- **A force-push the permission layer refuses means merge, not retry.** Put the branch back
  on its pushed head (`git -C <wt> reset --hard origin/<branch>`), merge the trunk into it,
  run the same tests, push plainly.
- **Wait for the branch's check before merging.** On a repo with no required checks,
  `gh pr merge` (`--auto` included) merges at once while the check is queued: run
  `gh run watch <id> --exit-status` first.
- **A merge queue does the rebase and the test.** When the trunk has one, use
  `gh pr merge <n> --auto`; rebase by hand only on a textual conflict, which
  `git merge-tree --write-tree --name-only origin/<default> origin/<branch>` shows (exit 1).

**Prove each merge before the next.** Run the check in `../start-issue/trunk.md` (content
form first, then its two fallbacks in order). Siblings that edit different sections of one
file make the content form fail on its own, so only a line the fallbacks find missing is a
drop. A PR reading `MERGED` merged into its base, which in a batch is not always the trunk;
a drop stops the sequence, and the recovery is the cherry-pick in `trunk.md`, never a
force-push of the merged branch.

Remove the worktree before deleting its branch: `git branch -D` refuses a branch a worktree
holds, and that error arrives after the merge, reading like a failed merge.

## Step 5: Close the set

Move to done **only the issues Step 4 saw land on the trunk.** One whose commits are not on
the trunk stays where it is, named in the summary with its recovery.

Re-read every issue's state after the merges, Contributes links included:

- one the integration closed at merge while its proof is pending goes back to its review
  state, its due date left as the not-before date;
- one the integration pulled back to In Progress (a rebase, a force-push, the merge) goes
  back to review.

An epic moves to Done only after every child is Done, the ones skipped in Step 0 included.

Then run `toolbox:adhd-summary` **once for the batch**: what merged, what still needs the
user, what got filed. Anything left undone is named there with why.
