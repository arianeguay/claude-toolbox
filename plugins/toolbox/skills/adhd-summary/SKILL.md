---
name: adhd-summary
description: Compress any conversation (research, decision, debug, brainstorm, planning, or a finished task with a PR) into a fixed skimmable list of what to retain, what was decided, what is open and what to do next; adds a merge/don't-merge verdict when a PR/MR exists. Use when the user says "/adhd-summary", "summarize this", "résume-moi ça", "what do I need to know", "can I merge this" — or at the end of a task when the user is running several sessions at once and will not read a long report. Produces a fixed block, never prose.
user-invocable: true
metadata:
  toolbox-tested-with: "claude-opus-5-5"
  toolbox-tested-on: "pending"
---

# ADHD Summary

Hand back the few facts that decide what the reader does with this conversation in the
next 60 seconds. Nothing else.

**Who this is for:** someone with several sessions open at once, late in the day, who
merges fast and will not read a PR body. Assume they have forgotten the task. Assume they
read the first line and the bold labels, and nothing in between.

**Core principle:** the summary is not a shorter report — it is what the reader needs to
act or to remember. If it
does not change what they do next or what they will need tomorrow, it does not go in.

---

## When to use

- `/adhd-summary`, "summarize this", "résume", "what do I need to know", "can I merge this"
- End of a task, right after a PR/MR is opened
- The end of any conversation, or a checkpoint in a long one: research, debugging, a
  decision, brainstorming, planning
- The user comes back to a session that ran while they were elsewhere

Mid-conversation is fine: the generic block needs no finished work.

## Step 0 — Pick the mode

| Mode | When (any one is enough) | Block |
|---|---|---|
| **Task** | An **open** PR/MR from this conversation, or work on this branch that is not yet on its base | Verdict block (Steps 2-3) |
| **Generic** | Anything else | Generic block (Step 3b) |

A conversation that produced a PR *and* a decision the user must remember gets the task
block; the decision goes under `NEEDS YOU`.

**Already merged is not task mode.** All three verdicts answer one question — should this be
merged — so a conversation whose PRs have all landed has no verdict to give, and Step 5 would
hand back `gh pr merge` on a merged PR. Take the generic block: what holds now, what was
decided, what is still open.

**Do not read "not yet on its base" from `git log BASE..HEAD`.** After a squash merge the
branch's original commits are not ancestors of the trunk, so that range still lists them on
work that landed perfectly, and the mode flips to Task on a finished conversation. Check the
PR state, or compare content the way `start-issue/trunk.md` does.

---

## Step 1 — Gather

**Generic mode:** the conversation is the only source. Reread it; do not run git.

**Task mode**, in this order, stopping as soon as you have the verdict:

1. **This conversation** — if the work happened here, it is the best source.
2. **The branch** — if it didn't. Set `TRUNK`, then `BASE` (the PR/MR target, else
   the trunk), with the two blocks in `../start-issue/base.md`, then:

```bash
git log --oneline "origin/$BASE..HEAD" | head -20
git diff "origin/$BASE...HEAD" --stat
```

3. **The PR/MR** — `gh pr view` / `glab mr view`, plus CI state.

You need four things and only four: what is true now that wasn't before, whether the
change was actually verified, what a merge would make irreversible, and what got left out.

---

## Step 2 — Decide the verdict (task mode only)

One of exactly three. Pick with this table:

| Verdict | When |
|---|---|
| `MERGE IT` | Change does what it claims, it was verified by something that ran, nothing left needs a human decision |
| `DON'T MERGE YET` | Anything was left unverified, a claim in the PR body is unproven, or a decision is open |
| `YOUR CALL` | The work is sound, but it encodes a choice only the user can make (a trade-off, a cost, a convention) |

**Unverified means don't merge.** The reader merges fast; "I believe it works" is the
failure mode this skill exists to catch. If the tests weren't run, say so as the verdict
reason — never as a footnote.

---

## Step 3 — Emit the block (task mode)

Fixed shape. Do not improvise a nicer one. Nothing comes before the verdict line and no code
fence goes around the block; the only line after it is the Step 5 next action.
<!-- compense: claude-opus-5-5 — opened with a sentence above a fenced block (2026-12) -->

```
<VERDICT>: <the one reason, under 10 words>

<One line: what is true now that wasn't before. Plain words.>
<One line: how it was verified, or "not verified".>

NEEDS YOU (n)
1. <imperative action>: <why, one line>
2. ...

FILE THESE (n)
1. <issue title>: <why it matters, one line>
2. ...

CAPTURE: <see Step 4b>
Skipped <n> things that don't need you.
```

Rules for the block:

- **The labels are literal.** The first line starts with the verdict exactly as written in
  Step 2, capitals and colon included (`DON'T MERGE YET:`), and the headings stay
  `NEEDS YOU (n)`, `FILE THESE (n)`, `CAPTURE:` and `Skipped`: no bold, no rewording, no
  translation, whatever language the rest is in. The reader scans for those words; "No,
  don't merge it yet" or "**Needs you**" hides them.
  <!-- compense: claude-opus-5-5 — rewrote the verdict as a sentence and the headings as bold title case, in 2 of 3 runs (2026-12) -->
- **Two lines of summary. Never three.** However big the task was.
- **Max 3 items** under each heading. If there are more, the bar was too low — re-filter.
- **One fact per line**, under ~90 characters. No sentence spans two lines.
- **Drop empty sections entirely.** `NEEDS YOU (0)` is noise; absence says it already.
- **No ticket key alone.** `STU-1147` means nothing at 8PM — write `STU-1147 (the erosion
  measurement one)`.
- **No vocabulary the session invented.** Name the thing in words that worked before this
  task started.
- **No mechanism.** Why it works, how it was built, what was considered — all cut. The
  verdict reason is the only reasoning that survives.
- **Keep the skipped count.** It proves the filter ran and stops the reader wondering what
  was hidden. Say `Skipped nothing.` when there was nothing.

---

## Step 3b — Emit the block (generic mode)

```
<Topic in ~8 words>: <where it landed, one line>

KEEP (n)
1. <fact or conclusion still useful tomorrow>

DECIDED (n)
1. <choice>: <why, one line>

OPEN (n)
1. <question or blocker>: <who has to resolve it>

DO (n)
1. <imperative action, first one doable in under 2 minutes>

CAPTURE: <see Step 4b>
Skipped <n> things that don't need you.
```

What each section takes:

- **KEEP** (max 5): facts, findings, numbers, names, commands the reader will look for
  again. Not what was discussed, only what is now known.
- **DECIDED** (max 3): choices actually made, with the reason. A rejected option is only
  listed when the reader might re-propose it.
- **OPEN** (max 3): unanswered questions and blockers, each with who unblocks it.
- **DO** (max 3): concrete actions, ordered. The first must be startable now.
- Same rules as the task block: nothing before the topic line, no code fence around the
  block, literal labels (`KEEP`, `DECIDED`, `OPEN`, `DO`), one fact per line under ~90
  characters, drop empty sections, no session-invented vocabulary, no mechanism, keep the
  skipped count.
- No verdict line, no `FILE THESE`. Follow-ups go under `DO` or `OPEN`.

---

## Step 4 — What earns a line (task mode)

**NEEDS YOU** — only these four:

1. Merging makes it irreversible (data, migration, published record, deploy).
2. A decision only the user can make is still open.
3. A claim in the PR body isn't backed by something that ran.
4. It will collide with another session running right now.

**FILE THESE** — work the user would regret losing: a deferral made during the task, a bug
found and left alone, a gap the change exposes. Each gets a title they'd recognise cold and
one line of why. **Do not file them here** — offer `toolbox:issues-candidate`, which has the
tracker metadata and the approval flow.

Before listing an item, check it is still open. Something fixed live during this same
session — a config edited on a remote host, a follow-up applied while gathering context —
is not a follow-up; it belongs in the two-line summary or nowhere, never in FILE THESE
worded as both done and pending in the same breath.

Everything else — refactors done, tests added, files touched, options weighed, things that
went fine — is skipped. It goes in the count, not on the page.

---

## Step 4b — The CAPTURE line (both modes)

Always present, one line, so the reader never wonders whether to run these. Decide from
the conversation with these tests:

| Skill | Recommend when (any one) |
|---|---|
| `/toolbox:issues-candidate` | A deferral, a bug found and left alone, a TODO added, a test/doc gap, or a follow-up someone said "later" about, and it is not yet filed or fixed |
| `/toolbox:what-did-we-learn` | A trap that cost real time, a convention or constraint discovered, a measured fact, or a decision whose reason would be lost, and it is not already in a CLAUDE.md, memory or the code |

Forms, first match wins:

- Both: `CAPTURE: run /toolbox:issues-candidate (<n> unfiled: <one clause>), then /toolbox:what-did-we-learn (<one clause>)`
- One: `CAPTURE: run /toolbox:<skill> (<one clause of what it would capture>)`
- Neither: `CAPTURE: nothing worth filing or remembering.`

Order when both: `issues-candidate` first, since unfiled work is lost when the session
closes. Never recommend on a hunch: no test hit means `nothing`. This line replaces the
old "offer issues-candidate" step, and `FILE THESE` stays the list of the issues themselves.

---

## Step 5 — Offer exactly one next action

One line, after the capture line. Generic mode: the first `DO` item, or nothing when `DO`
is empty. Task mode: the one the verdict implies:

- `MERGE IT` → "Merge: `gh pr merge <n> --<method>`", with the first method the repo allows
  among squash, merge and rebase, read from `gh repo view --json
  squashMergeAllowed,mergeCommitAllowed,rebaseMergeAllowed`. A hardcoded `--squash` fails
  on a repo that allows merge commits only (family-timeline, 2026-10-25).
- `DON'T MERGE YET` → the single command that closes the gap ("Run `make test` — 30s").
  Name the exact command: read it from the repo (`package.json` scripts, a `Makefile`)
  without running it, never "the repo's test command" or "`npm test` if that's the script".
  <!-- compense: claude-opus-5-5 — ended on "the repo's test command" instead of a command (2026-12) -->
- `YOUR CALL` → the one question, asked once, answerable in a word

Never offer two. Never end with "let me know if you want more detail" — if detail matters,
it was a line in the block.

---

## Example

```
DON'T MERGE YET: the suite never ran on this branch.

Bake-off runs now say when a reviewer was missing a tool, instead of failing.
Not verified: tests unrun since the last commit.

NEEDS YOU (1)
1. Decide: annotate or fail? Shipped as annotate, since a failing gate would block comparisons.

FILE THESE (1)
1. qa_coverage has the same blind spot, left alone deliberately: its reader has no tools.

CAPTURE: run /toolbox:issues-candidate (1 unfiled: the qa_coverage blind spot)
Skipped 6 things that don't need you.

Next: `make test` (about 30s), then merge.
```

---

## Don't

- Don't open with what you're about to do, or close with a recap
- Don't explain the implementation, however interesting it was
- Don't hedge a verdict — "probably fine" is `DON'T MERGE YET`
- Don't pad a section to look thorough; an empty one is a good outcome
- Don't list what went well
- Don't use emoji, and don't use more than one marker style
- Don't file issues from this skill
- Don't produce a verdict block when there is no PR/MR
