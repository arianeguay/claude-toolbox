---
name: start-issue
description: Take a tracker issue from "link pasted" to "PR open, issue in review" — reads the issue, creates the branch/worktree the tracker names, moves it to In Progress, builds it (directly if simple, plan-first if complex), opens the PR/MR, then moves it to In Review. Use whenever the user drops a bare issue link or key (Linear/GitHub/GitLab URL, `ABC-123`, `#42`) with no other instruction, or says "start this issue", "pick this up", "commence ce ticket". Do NOT use to file a new issue (that's `issues-candidate`) or to plan without building.
user-invocable: true
metadata:
  toolbox-tested-with: "claude-opus-5-5"
  toolbox-tested-on: "pending"
---

# Start issue

One entry point for "here's a ticket, go". A bare issue link is a full instruction: it means run every step below, in order, without asking between them.

**Principle:** the tracker is the source of truth for the branch name, the state names, and the scope. Never invent a branch name the tracker already owns, and never leave the issue's state lying about where the work actually is.

The build steps delegate to the other toolbox skills — this file is the spine, not a reimplementation.

---

## Step 0 — Resolve the input

Accept any of: a tracker URL, a bare key (`ABC-123`), or "the current branch's issue".

The session's own branch is the trunk (Step 2), so "the current branch" means a worktree's branch, not `git branch --show-current`:

```bash
git worktree list | grep -oiE "${TICKET_PREFIX:-[A-Z]{2,}}-[0-9]+" | tr '[:lower:]' '[:upper:]' | sort -u
```

More than one match → ask which; the session has no cwd to answer it for you.

Pick the tracker adapter from `trackers/<TRACKER>.md` (`TRACKER` in `PROFILE.md`, else inferred from the URL host). No adapter for the host → stop and say so; don't half-run the flow.

**Group input.** `start-batch` may hand over a group: several keys in order, one branch
name, one PR title and one Resolves line per key. Then Step 1 reads every key, Step 2 cuts
one worktree on the given branch, Steps 3 and 7 move every key, Step 5 commits one issue at
a time with its key as the commit prefix, Step 6 uses the given title (no key) and every
Resolves line, and Step 8 prints its seven lines once per key, sharing the branch and PR.

## Step 1 — Read the issue

Read the full issue: title, description, labels, state, estimate, priority, relations, **and its comments** — decisions often live only there. Follow `blockedBy` links far enough to know whether this issue is startable at all.

**A blocked issue does not start.** If an open blocker exists, say which one and stop. That is the only step that aborts the flow silently-free. A blocker whose PR is already open is not a stop under `start-batch`: see its "A blocker that already has an open PR" rule.

**Test the blocker's reason before obeying it.** A `blockedBy` link records a causal claim made when the issue was filed, and it outlives the reasoning behind it. Find the sentence (in either issue, or its comments) that says why it blocks. If that reason is a fact a cheap read-only check can test (a config value, free space, a file's presence), run the check first:

- Claim holds, or it is not cheaply testable (a pending decision, another PR's code) → stop, as above.
- Claim is disproved → do not stop silently and do not start silently. Report the evidence, propose removing the relation with a comment on the issue carrying it, and continue only once that is done.

Observed 2026-09-30 on STU-1875: blocked by a full-disk fix on the premise that the disk made journald drop history. Two read-only commands showed 2.3G free and the journal kept in RAM. Obeying the link would have parked STU-1875 and the two issues chained behind it, on a milestone whose critical path was a 7-day measurement.

**An issue that already carries an MR/PR does not start from scratch.** Read the issue's attachments before Step 2: a PR/MR link there means work exists, and the tracker's own state may be lying about it. Check that PR's state with the host CLI:

- **Merged** → run the check in `trunk.md`. Work on the trunk → set the tracker's done state (Step 3's adapter, matched by the `completed` type), report with `verdict already shipped — <PR>, merged <date>`, and skip Steps 2-7. Work NOT on the trunk → the recovery in `trunk.md`, never a fresh build of the same spec.
- **Open** → resume: attach the worktree to that existing branch (the second shape in Step 2). Never cut a second worktree for the same issue.
- **Closed unmerged** → say so, then continue as a fresh start.

**A worktree you did not create is someone else's until proven otherwise.** Before resuming into an existing worktree for this issue, run `git -C <wt> status --short` and `git -C <wt> log --oneline @{u}..HEAD` (or `origin/<default>..HEAD` with no upstream). Uncommitted changes or unpushed commits that this session did not write mean another session may be mid-build: stop and ask, and never resume into it silently. Observed 2026-09-29 (STU-1785): a second session adopted a first session's worktree under the "never cut a second worktree" rule, edited a file the first was about to edit, and opened PRs on its unpushed commits.

The stale worktree is not the signal — a worktree whose branch merged days ago looks exactly like one mid-build, and its branch being `[gone]` on the remote reads the same way. Measured 2026-09-21: an issue sat in progress six days after its MR merged, with that worktree still attached; the flow was one `git worktree add` from re-doing shipped work.

**An issue that ships no code does not get a worktree.** The test is the deliverable, not the body's wording: a written decision (a design issue), a physical object, a device or account setting, or a build already split into a related issue has nothing to branch for. Skip Steps 2 and 3. For a physical object or a setting, ask for its current state first (a photo, a read, a test result) before proposing any design: it may already exist. Then check each acceptance criterion against live evidence. Every one met → close it the way `issues-candidate` 6E does: the evidence comment answering each criterion, then the done state. Any still open → leave the state alone and report the open ones, one line each, in place of Step 8. Observed 2026-09-27 on STU-1709: an "Idée / Pas scopé" note naming hardware read like a build, while the NFC tag it asked for was already written and tested; the right outcome was an evidence comment and Done, reached only because the user sent photos unprompted. Measured 2026-09-22 on STU-1587: In Review with no PR, its build split into STU-1632, and the one open criterion (a Sonarr hook firing on a real import) needed a check, not code. Only a close read of the body kept the flow from cutting a worktree for it.

**A public deliverable asks one question before it builds.** When the change lands on a surface anyone can read (a public site, a public repository, a published document), ask the user what it reveals about where things are kept and how they are protected, before Step 2, even when the issue itself names the page. Accurate is not the same as safe to publish. Observed 2026-10-04 on STU-1858: a compliance issue asked for a public privacy policy; the page stated truthfully where the bank data lived and how it was guarded, and was reverted the day it went live.

**Backfill before building.** If the user's `CLAUDE.md`/`PROFILE.md` defines an issue standard (title form, description sections, required labels, estimate, priority), bring the issue up to it now, in one save, without asking. No standard defined → skip this, don't invent one.

**Draft rewrites through the environment's issue skill.** Both the backfill above and the re-scope below rewrite the issue's body, so they answer to whatever already owns issue prose here: check the available-skills list for a project- or user-level issue-creation skill (e.g. `linear-issue-creator`, a repo's own `new-ticket`) and let it shape the description — headings, forbidden sections, tone, and its provenance footer. It encodes team conventions this skill cannot know. None installed → follow the `CLAUDE.md` standard directly and end the body with `<sub>🤖 Rewritten with <code>/start-issue</code></sub>`, so a later reader can tell machine-drafted scope from the reporter's own words.

**Re-scope a stale issue.** If part of it already shipped, rewrite the description down to what actually remains and say the scope changed. Never implement a spec the codebase outgrew. Keep the reporter's framing where it still holds — a re-scope trims what shipped, it does not relitigate why the issue exists.

## Step 2 — Branch and worktree

Get the branch name **from the tracker** (adapter says how). Trackers own this — a hand-rolled name breaks their branch↔issue linking. No tracker-provided name → derive `<key-lowercased>-<kebab-title>` and say you derived it.

Two shapes, and the adapter says which one applies:

- **The tracker only names the branch** (Linear): create it locally.
  ```bash
  git worktree add --no-track -b <branch> .worktrees/<branch> origin/<default-branch>
  ```
- **The tracker creates the branch server-side** (GitHub `gh issue develop`, GitLab's branch API): the branch already exists on the remote and carries the link. **Attach** the worktree to it — creating a second local branch of the same name silently discards the link.
  ```bash
  git worktree add .worktrees/<branch> <branch>
  ```

Every task gets its own worktree, and the main checkout is never branch-switched.
Mechanics, the path contract and the rules for addressing one live in
`toolbox:use-git-worktree`; what follows is only what is specific to starting an issue.

### When the issue's premise lives in an unmerged PR

Cut the worktree from that PR's branch — you need its code to build on. But **open the PR against the trunk anyway**, and say the diff carries the base PR's commits until the base merges.

The alternative, basing the PR on the parent branch, is a stacked PR, and it fails in the direction that looks like success: when the base merges first, the child merges into a dead end, reports `MERGED`, and the trunk gets none of the work. See `trunk.md`. The stacked diff is cleaner to review; the failure is silent. Take the noise.

If a stacked base is chosen anyway — the base is huge, the reviewer asked for it — that is a decision, not a default, and it carries two obligations: retarget the child to the trunk the moment the base merges (`gh pr edit <n> --base <trunk>`), and Step 8 reports the base rather than staying quiet about it.

**On GitLab, stack on the base branch.** A base MR set to delete its source branch on merge retargets the MRs that target that branch to its own target, by itself, so the dead end above cannot form. There, the child MR targets the base MR's source branch, its body says `Stacked on !<base>` instead of carrying the base's commits, and the base must have "delete source branch" set. After the base merges, read the child's target back (`glab mr view <n> -F json | jq -r .target_branch`) before merging it. GitHub has no such retarget: keep the trunk as the target there. Asked for on 2026-12-01, when two MRs opened against the trunk showed all of their base MR's files.

**The worktree holds the files, not the session.** Do not move the session's cwd into it — no `EnterWorktree`, no `cd`. Sessions are keyed by cwd, so a session that entered a worktree is filed under that path: `claude --resume` from the main checkout will not list it, which after a crash is indistinguishable from a session that never existed, and removing the worktree strands it for good.

So address the worktree explicitly for the rest of the flow — `git -C <path>`, `make -C <path>`, absolute paths for every read and write. Set `WT=$(pwd)/.worktrees/<branch>` once and use it. A bare `git` command now lands on the trunk, so confirm the worktree before the first edit, and never on `pwd`:

```bash
git -C "$WT" branch --show-current   # must print <branch>
```

## Step 3 — Move the issue to In Progress

Adapter step. Set the in-progress state and assign the issue to the user if it's unassigned. Do this **after** the worktree exists, so the tracker never claims work that has no branch.

Not every tracker has workflow states — GitHub and GitLab issues are only open/closed, and the state lives in a Project field or a scoped label, or nowhere. The adapter says which mechanism the repo actually uses; when it has none, assignment is the whole signal and the Step 8 report says so. Never fake a transition, and never close an issue to mean "moved on".

## Step 4 — Triage: simple or complex

Read enough code to answer this honestly; don't classify from the title.

**Simple — build directly.** All of:
- ≤3 files touched, no new file that needs a home decision
- no new dependency, schema/migration, or public API/contract change
- the approach is obvious from the issue plus the code you just read
- no open product/UX decision left in the issue
- an existing test path covers it (or the test to add is obvious)

**Complex — plan first.** Any one of:
- 4+ files, or a change crossing package/service boundaries
- new dependency, migration, or contract change
- two defensible approaches with a real trade-off
- the issue leaves a decision to whoever picks it up
- you can't name the verification before writing code

Print the verdict and the criterion that decided it, in one line.

**Complex path:** invoke `toolbox:plan`. Present the trade-off in the side-by-side pros/cons form with a recommendation, get one confirmation, then build. That confirmation and Step 1's public-deliverable question are the only stops in the whole flow.

## Step 4.5 — Check what else is already in flight

Step 4 named the files this issue will touch. Before writing to any of them, find out who else
is already writing to them. The tracker's open issues and the host's open PRs both answer it,
and neither is Step 1's attachment check, which only covers *this* issue.

```bash
for n in $(gh pr list --state open --json number -q '.[].number'); do   # glab mr list
  gh pr view "$n" --json number,headRefName,files \
    -q '[.number, .headRefName, (.files[].path)] | @tsv'
done
```

Search the tracker for open issues naming the same file or subsystem (the adapter's search call).
A hit means one of three things, and the flow continues either way; say which:

- **Already fixed there.** Drop that part of the scope, say so, and link the other issue. Do not
  re-fix it: two PRs fixing one defect conflict on the exact lines both changed.
- **Same file, different lines.** Build as planned, and expect a rebase rather than a clean merge.
- **Same lines, both open.** Propose a merge order instead of resolving it unilaterally, and tell
  the other session (`toolbox:message-other-session`). Work already merged is rebased onto, never
  rewritten.

Measured 2026-09-22: three open PRs edited one 40-line script the same afternoon, two of them on
the same lines, and one carried a flag the other author had not found. Nothing surfaced the
overlap until `toolbox:issues-candidate` deduped against the tracker at the very end, after the PR
body was written. Finding it here costs one command; finding it at Step 6 costs a rewritten diff.

Cheap enough to run on a simple issue too. Skip it only when the diff creates new files and
touches nothing that already exists.

## Step 5 — Build

Small, logical commits — one per change, not one per session. Commit as you go, not in a pile at the end.

Real data stays in the issue: a name, address, team or timestamp the issue quotes from a real person or mailbox is replaced with an invented value before it enters code, a test, a commit message or the PR body. A pushed commit stays reachable by SHA after a squash (STU-2077).

Scope discipline: every changed line traces to the issue. Findings outside it go to `toolbox:issues-candidate` at the end, not into this diff.

**An issue that links a design gets compared to it before Step 6.** Screenshot the built screen next to the design's matching screen, at the same viewport, and list every difference: layout, color, control, column, wording. Each one the issue did not ask for is a question to the user before the PR opens, never a line in the PR body. Observed 2026-12-11 on GRA-4358: the MR shipped five departures from its design canvas (panels, tag colors, the Undo control, a column, the period picker), found only when the user asked why the page did not look like the design.

## Step 6 — Ship

```
toolbox:mr-ship        # full for a complex issue, short for a simple one
```

That runs the mechanical checks, the diff hygiene pass and `toolbox:create-or-update-mr`, then pushes and opens the PR/MR. The description **must** carry the issue key behind the magic word of the link type chosen below. A bare key links nothing.

Skill missing → push and open the PR by hand (`gh pr create` / `glab mr create`) with that same line in the body.

### Choose the link type

Decide from the issue's proof criteria, not from the diff:

| Type | When |
| -- | -- |
| **Resolves** | This is the issue's last open PR, and merging it satisfies every proof criterion the issue states (tests, CI). |
| **Contributes** | The issue stays open after merge: its proof needs a post-merge run or a calendar gate (a due date), a manual or host step remains after the merge, or another PR for the same issue is still open. A manual check done while the PR is in review (the walkthrough an issue's verification section describes) runs before the merge, so it does not make a PR Contributes. |
| **Related** | The PR advances none of the issue's proof criteria: a fix found along the way. |

Unsure between Resolves and Contributes → Contributes. A wrong Contributes costs one manual close, and nothing reminds anyone to make it (three issues sat in review 1 to 4 days after their MRs merged, 2026-11); a wrong Resolves closes an unproven issue at merge, and nothing reopens it.

The key goes in the PR/MR **title** only for Resolves. The adapter gives the words for each type.

### A review that lands before the flow ends

A review on this PR (a bot's, often within minutes) is fixed through
`toolbox:review-comments-resolver`, never by hand: it claims the review with a 👀 before the first
fix and leaves alone one that another actor's 👀 already holds (`../review-comments-resolver/claim.md`).
A reviewer bot's own rework agent may be fixing that review already; two fixers on one branch push
over each other.

## Step 7 — Move the issue to In Review

Adapter step. Set the in-review state and link the PR/MR back on the issue, through the tracker's native link (the Step 6 link-type line, a Linear attachment), not just a comment.

**Re-read the state before reporting it.** A tracker integration reacts to the PR opening on its own schedule and can overwrite the state you just set: Linear's GitHub integration moved two of seven issues back to In Progress after the save had returned In Review (2026-09-22). The save's response is not the final state. Read the issue again and set In Review once more if it moved.

## Step 8 — Report

Seven lines, no recap prose:

```
<KEY> <title>
branch    <branch>  (worktree <path>)
base      <base>  [not the trunk — see below]
verdict   simple | complex — <deciding criterion>
link      Resolves | Contributes | Related: <deciding criterion>
PR        <url>
state     <as read back from the tracker after Step 7>
```

`state` is the tracker's answer to the last read, never the state the flow set. Anything but In Review is the finding: report it as read.

`base` is read back from the PR, not from what Step 2 intended:

```bash
gh pr view <n> --json baseRefName -q .baseRefName    # glab mr view <n> -F json | jq -r .target_branch
```

Base is not the trunk → say that merging this PR will not put the work on the trunk, and name the retarget. Do not report `state In Review` as if the flow were clean; the stack is the finding.

**If a merge happened while this flow was running** — the user merged the PR mid-session, or the flow ran under `start-batch` — run the check in `trunk.md` before reporting anything as shipped, and report its verdict. A PR URL is evidence that a PR exists; it is not evidence that the trunk has the work.

Then run `toolbox:issues-candidate` if the build surfaced anything worth filing.

---

## Failure handling

Any step failing stops the flow and says which step and why — never continue to the next state transition on a failed one. Specifically: don't mark In Review without a PR URL, don't mark In Progress without a branch, and don't report a shipped state without the trunk check in `trunk.md`.
