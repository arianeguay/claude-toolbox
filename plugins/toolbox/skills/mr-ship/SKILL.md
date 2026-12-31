---
name: mr-ship
description: Use when ready to submit a PR/MR for review — runs the pre-review pipeline at one of three depths (full/medium/short). Full validates a complex new PR, medium a moderate one or a delta on an already-validated PR, short a trivial PR or the final gate before flipping draft to ready. Triggers - "ship it", "ready for review", "run the pre-review pipeline", "/mr-ship short". Not for only writing or updating a PR description (create-or-update-mr).
user-invocable: true
metadata:
  toolbox-tested-with: "claude-opus-5-5"
  toolbox-tested-on: "pending"
---

# Ship (pre-review pipeline)

One command from "code done" to "ready for review." Runs the toolbox skills in order, fixes what it can, tells you exactly what it can't. Provider-agnostic (GitHub `gh` / GitLab `glab`).

**Ship-only-what's-asked:** the pipeline catches scope creep, over-engineering, and cruft, then cuts it before the reviewer sees it.
**Automate everything possible;** when the pipeline needs a human, say exactly what to do — not what to think about.

Each step **invokes another toolbox skill** — this file is just the orchestration and order. If a step's skill isn't installed, note it and continue.

---

## Modes

Three depths. The axis is **how much human judgment the run involves** — which is also what makes the shallow modes fast.

| Mode | What it covers | Where it stops for you |
|---|---|---|
| **short** | Mechanical and objective only. Nothing that needs a judgment call. | the resolver table (PR exists), the history choice, the description approval |
| **medium** | short + diff hygiene (size, consistency, comments). Decisions about code, nothing to test off-screen. | short's stops + risky footprint, discussable uniformity and comment findings |
| **full** | medium + deep review and human validation (code paths, scope). The only mode that sends you into the app. | medium's stops + the context-validation list |

A failed type-check, lint or test stops every mode.

### Picking a mode

Explicit argument wins: `/mr-ship short`. With no argument, suggest one from what Step 0 already computed, print the reason, and let the user override:

| Situation | Suggest |
|---|---|
| No PR/MR yet + large diff (>10 files or >300 changed lines) or a new module/component | **full** |
| No PR/MR yet + anything smaller | **medium** |
| PR/MR exists + a new file, export or route since its last push | **medium** |
| PR/MR exists + only edits inside existing functions since its last push | **short** |
| PR/MR exists, in draft, flipping to ready | **short** |

Print one line and proceed: `Mode: medium (MR exists, 3 files, no new surface) — override: /mr-ship full`.

Suggest, never gate. If the user named a mode, do not second-guess it.

### What runs where

| # | Step | Skill | short | medium | full | Blocks? |
|---|------|-------|:--:|:--:|:--:|---------|
| 0 | Setup + behind-base guard | — | ✅ | ✅ | ✅ | **always** |
| 1 | Resolve review feedback (iterations only) | `toolbox:review-comments-resolver` | ✅ | ✅ | ✅ | only if user dismisses |
| 2 | Mechanical checks | `toolbox:mechanical-checks` | ✅ | ✅ | ✅ | never (accumulates) |
| 3 | Type-check + lint + tests | — | ✅ | ✅ | ✅ | on any failure |
| 4 | Footprint reduction | `toolbox:smallest-footprint` | ⏭ | ✅ | ✅ | waits on risky findings |
| 5 | Uniformity check | `toolbox:uniformity-check` | ⏭ | ✅ | ✅ | waits for go/skip on discussable findings |
| 6 | Comment audit | `toolbox:comment-audit` | ⏭ | ✅ | ✅ | waits on its table |
| 7 | Deep code review | *(see Step 7)* | ⏭ | ⏭ | ✅ | never (accumulates) |
| 8 | Context validation | `toolbox:context-validator` | ⏭ | ⏭ | ✅ | on missing tests, scope creep or a reported issue |
| 9 | Clean history | `toolbox:git-clean-history` | ✅ | ✅ | ✅ | never (presents options) |
| 10 | PR/MR description | `toolbox:create-or-update-mr` | ✅ | ✅ | ✅ | runs automatically |
| 10.5 | Proof check | `scripts/check_proof.py` | ✅ | ✅ | ✅ | **on any failure** |
| 11 | Draft state report | — | ✅ | ✅ | ✅ | never |

Step 1 runs in every mode: flipping draft to ready with unresolved review comments is the accident short exists to prevent. Context validation runs last among the checks, so the human tests the code that ships.

---

## Step 0 — Setup
Set `TRUNK`, then `BASE` (the PR/MR target, else the trunk), with the two blocks in
`../start-issue/base.md`, then:

```bash
BRANCH=$(git branch --show-current)
FILES=$(git diff "origin/$BASE...HEAD" --name-only | wc -l | tr -d ' ')
```
Print this line verbatim, as your first output, before the mode line: `Ship — {branch} → {BASE} ({FILES} files)` (for example `Ship — feat/x → main (1 files)`). It is the run's header, not a summary to reword. Detect whether a PR/MR already exists (`gh pr view "$BRANCH"` / `glab mr view "$BRANCH"`) — this drives both Step 1 and the mode suggestion.

### Step 0.1: Behind-base guard (blocks, never skipped)
Every step diffs three-dot (`origin/$BASE...HEAD`), which is blind to commits that landed on the base after the fork. On a behind branch, a later `git reset --soft origin/$BASE` or a naive squash turns already-merged work into phantom deletions no three-dot check sees.

```bash
BEHIND=$(git rev-list --count "HEAD..origin/$BASE")
echo "Behind $BASE by: $BEHIND commit(s)"
git merge-base --is-ancestor "origin/$BASE" HEAD && echo "up to date with base" || echo "BEHIND BASE"
```
If `BEHIND` > 0 → **STOP the pipeline** and report it. Offer `git rebase "origin/$BASE"` (it surfaces conflicts and drops, where `reset --soft` absorbs them), run it only on the user's yes, then re-run mr-ship from Step 0. If the branch was already pushed, the rebase needs a force-push: that takes a second yes, and uses `--force-with-lease`. Never `git reset --soft origin/$BASE` a behind branch. Before any push, the **two-dot** `git diff "origin/$BASE" HEAD --stat` must list no file you did not touch.

---

## Step 1 — Resolve review feedback (iterations only) — *all modes*
If a PR/MR already exists, invoke `toolbox:review-comments-resolver` first — no point re-shipping with feedback pending, and fixing it may invalidate later steps. If no PR/MR yet → report it as `⏭ Skipped — first ship`, verbatim.

## Step 2 — Mechanical checks — *all modes*
Invoke `toolbox:mechanical-checks`; under mr-ship it applies and commits the auto-fixables itself. Accumulate the rest. Never blocks.

## Step 3 — Type-check + lint + tests — *all modes*
Run the repo's check commands. Read them from `PROFILE.md` (`LINT_CMD`, `TYPECHECK_CMD`, `TEST_CMD`) if present; otherwise detect from the manifest (`package.json` scripts, `Makefile`, `pyproject.toml`, `composer.json`). A command neither yields → `⏭ Skipped — no <kind> command found`; do not invent one.

- Lint/format autofix produces changes → commit as `chore: fix lint/format`
- Type-check or tests fail → show the errors, **stop the pipeline**, ask the user to fix

Re-run these commands after any later step that commits (4 to 7), before Step 8.

## Step 4 — Footprint reduction — *medium, full*
Invoke `toolbox:smallest-footprint`. Runs *before* validation: clean the diff, then validate the lean version. Under mr-ship it applies `[safe]` findings itself and presents the rest; with no PR yet it diffs against the remote default branch.

## Step 5 — Uniformity check — *medium, full*
Invoke `toolbox:uniformity-check`. Auto-applicable alignments applied silently; discussable ones presented with the canonical reference (go/skip/discuss).

## Step 6 — Comment audit — *medium, full*
Invoke `toolbox:comment-audit` — audits *all* comments in changed files (incl. pre-existing ones now stale relative to the diff), not just newly-written ones. Applies approved cut/fix/add.

## Step 7 — Deep code review — *full only*
Run **the first** deep-review capability the environment has, and only that one:
1. a code-review skill or command (e.g. `/code-review`);
2. one review agent (`code-reviewer`, or a project auditor);
3. CodeRabbit CLI.

Accumulate findings, propose auto-fixes. None available → `⏭ Skipped — no deep-review tool available`. Never blocks.

## Step 8 — Context validation — *full only*
Invoke `toolbox:context-validator` on the final code. Scope discipline + code-path analysis automatically, then a ≤5-item human action list. Wait for "Done"/"Found an issue". Blocks on missing tests, confirmed scope creep or a reported issue.

## Step 9 — Clean history — *all modes*
Invoke `toolbox:git-clean-history` on the whole branch (`merge-base(HEAD, origin/$BASE)..HEAD`, not `@{upstream}..HEAD`). It presents squash/rebase/leave options; never auto-squashes.

## Step 10 — PR/MR description — *all modes*
Invoke `toolbox:create-or-update-mr`. Generates/updates the title + description from the final diff and pushes after preview.

In **short** mode, skip the regeneration when nothing new surfaced (only fixes/polish since the last description) → `⏭ Skipped — description up to date`. Judge from the diff surfaces, not from commit-message conventions.

## Step 10.5 — Proof check — *all modes, blocks*
Scripts live next to this file; set `SKILL_DIR` to this skill's folder. Run the check on the
body the PR/MR carries now (after Step 10's write, or as it is when Step 10 skipped):

```bash
gh pr view "$BRANCH" --json body -q .body > /tmp/pr-body.md   # glab mr view "$BRANCH" -F json | jq -r .description
python3 "$SKILL_DIR/scripts/check_proof.py" --body /tmp/pr-body.md \
  --title "$(gh pr view "$BRANCH" --json title -q .title)" --repo .
```

Pass `--git <path>` when the git to use is not the one on `PATH`. No PR/MR reachable from here
(no CLI, no network) → run it on the body the user points to, never skip it.

It fails, one `FAIL line N: ...` per fault, when the body has no `## Proof` section, a `Ran`
line names no commit or names one older than a later commit that changes files, an `After
merge` or `Left out` line shares the PR with a closing word for the same ticket, or an image
or clip link in the section does not answer. A partial line is about the tickets named before
its last comma, so write the destination after it (`Left out: docs, in ABC-3`). Any `FAIL` →
**stop the pipeline** with the failing lines verbatim, and never take the PR out of draft,
even when asked in this turn. A stale `Ran` line is fixed by rerunning the check on the
current head and rewriting the line (`toolbox:create-or-update-mr` Step 3.6), then running
this step again; never by editing the commit id alone.

## Step 11 — Draft state report — *all modes*
**Never flip draft state.** Report it; the user flips it themselves.

```bash
# GitHub
gh pr view "$BRANCH" --json isDraft,url -q '[.isDraft, .url] | @tsv'
# GitLab
glab mr view "$BRANCH" -F json | jq -r '[(.title|startswith("Draft:")), .web_url] | @tsv'
```

- Still draft → `⏸ Validation passed — still in Draft. Flip it when you're ready: {url}`
- Already out of draft → `✅ Validation passed — already ready for review`

**Name the base when it isn't the trunk.** This pipeline ends at a PR, never at a merge, so
it cannot confirm a merge landed — but `BASE` from Step 0 is already the fact that decides
whether one can. If `BASE` is not the remote default branch, add a line: merging this PR
puts the work on `{BASE}`, not on the trunk, and it must be retargeted (`gh pr edit <n>
--base <trunk>` / `glab mr update <n> --target-branch <trunk>`) once its base merges. The reasoning and the recovery are in
`../start-issue/trunk.md`; do not restate them here.

Only strip the draft prefix / pass `--ready` if the user asks for it **in the same turn** ("and flip it ready"), and only after Step 10.5 printed `proof check: OK` on the current head. Otherwise leave it alone.

---

## Final report
One section per step that ran: `✅ {label} — {result}`, `⚠️ {label} — {detail}`, `❌ {label} — {blocker}`, or `⏭ Skipped — {reason}`. Where a step names its skip line (`⏭ Skipped — first ship`), print that line as written. Steps excluded by the mode are not listed as skips — name the mode instead.

```
STATUS: ✅ SHIPPED (medium)   |   Auto-fixes: {N}   |   Commits added: {N}
```
Use `❌ BLOCKED` if any step blocked. No decorative boxes, no empty sections.

---

## Error handling
| Situation | Action |
|-----------|--------|
| No PR/MR yet | Skip step 1 (description still runs to create it) |
| A step's skill not installed | Note `⏭ Skipped — skill not installed`, continue |
| No lint/type-check command found | Note `⏭ Skipped`, continue — never invent one |
| User dismisses a skill mid-flow | Stop pipeline, return to user |
| Step 8 issue reported | Help fix, re-run Step 3 checks, then Step 8 |
| CLI unavailable | Fall back to the remote default branch for `BASE` |
| User asks to flip draft explicitly | Only then strip the draft state, after Step 10.5 passed |
| Step 10.5 fails | `❌ BLOCKED`, print its FAIL lines, leave the draft state alone |
