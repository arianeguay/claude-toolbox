---
name: create-or-update-mr
model: haiku
description: Draft or update a PR/MR title and description from the branch diff, then push and open it after validation. Triggers - "create an MR/PR", "open a merge request", "describe MR/PR", "write a PR description", "prepare the merge request", "update the MR", or before pushing a branch for review.
metadata:
  toolbox-tested-with: "claude-opus-5-5"
  toolbox-tested-on: "pending"
---

# PR/MR Description

Generate or update a professional PR/MR title + description from the branch diff, then push after user validation. Provider-agnostic (GitHub `gh` / GitLab `glab`).

## Process
1. Gather context (branch, base, ticket, diff)
2. **Check for an existing PR/MR** — fetch its current title + description
3. Analyze the diff (intent, decisions, risks, UI?)
3.5. **If UI changed:** capture real screenshots via Chrome DevTools MCP (clips via `playwright-cli` for interactions), upload, embed
3.6. **Map the ticket's verification to proof**, one line per check
4. Generate or update title + description, **preserving existing content**
5. Present to the user for approval
6. Push (create or update)

---

## Step 1 — Context

Set `TRUNK` with the trunk block in `../start-issue/base.md`, then:

```bash
BRANCH=$(git branch --show-current)
ROOT=$(git rev-parse --show-toplevel)
# PROFILE.md supplies per-project values; repo root wins over the machine-wide copy.
# Every key is optional — an unset key falls back to detection, never to a guess.
prof() { sed -n "s/^$1=//p" "$ROOT/PROFILE.md" ~/.claude/PROFILE.md 2>/dev/null | grep . | head -1; }

# Base = TRUNK, the remote's default branch. origin/HEAD already resolves repos
# whose trunk isn't `main` (origin/HEAD -> origin/develop), so no key is needed
# for the common case.
# hotfix/* targets the production branch: PRODUCTION_BRANCH if set, else master
# if it exists on the remote, else the default.
PROD=$(prof PRODUCTION_BRANCH)
case "$BRANCH" in
  hotfix/*) TARGET=${PROD:-$(git show-ref --verify -q refs/remotes/origin/master && echo master || echo "$TRUNK")} ;;
  *)        TARGET="$TRUNK" ;;
esac
git rev-parse --abbrev-ref @{upstream} 2>/dev/null || echo "NOT_PUSHED"
BASE=$(git merge-base HEAD "origin/$TARGET")
# TICKET_PREFIX narrows the match to the repo's own tracker, so a branch like
# feature/gra-3233-... can't yield a key from some other prefix in the name.
PREFIX=$(prof TICKET_PREFIX)
TICKET=$(echo "$BRANCH" | grep -oiE "${PREFIX:-[A-Z]+}-[0-9]+" | head -1 | tr '[:lower:]' '[:upper:]')
# Overview first. Exclude lockfiles/snapshots/generated files so the diff stays readable.
git diff --stat "$BASE"..HEAD -- . ':(exclude)*lock*' ':(exclude)*.snap'
git log --oneline "$BASE"..HEAD
git diff "$BASE"..HEAD -- . ':(exclude)*lock*' ':(exclude)*.snap'
```
If not pushed, push first (`git push -u origin "$BRANCH"`) — **ask before pushing** if the user hasn't said to. If no ticket id in the branch name and the repo uses one, ask.

**On a large branch, do not dump the whole diff.** A multi-thousand-line diff can trigger a context compaction mid-skill, and the description then gets written from a summary of the diff rather than the diff — which is how a "Decisions" section ends up describing work that isn't there. Read the `--stat` and the commit log, pick the files that carry the change, and pull targeted diffs of those (`git diff "$BASE"..HEAD -- <path>`). Reach for the full diff only when the branch is genuinely small.

---

## Step 2 — Check for an existing PR/MR (NEVER SKIP)

Skipping loses screenshots, user edits, and bot comments on update. Run it even when
Step 1 printed `NOT_PUSHED`: a missing local upstream does not mean the remote has no
branch or PR of that name (another clone or session may have pushed it), and the check is
one call.
<!-- compense: claude-opus-5-5 — skipped this check on an unpushed branch, in 3 of 3 runs (2026-12) -->

```bash
gh pr view "$BRANCH" --json number,title,body,url,isDraft 2>/dev/null \
  || glab mr view "$BRANCH" -F json 2>/dev/null
```
If one exists, parse its body and identify content to **preserve**:
- Screenshots / images (`![...](...)`) that aren't the TODO placeholder — **never delete**
- User-added custom sections
- Bot sections (CodeRabbit, Bugbot/Cursor, etc.) — **never delete or regenerate**

Merge preserved content into `$DESCRIPTION` now, so by Step 6 it's complete.

---

## Step 3 — Analyze the diff
Area touched (→ scope) · primary intent (feat/fix/refactor/…) · non-obvious decisions · risk zones (shared code, data mutations) · UI change? (→ screenshot).

---

## Step 3.5 — Capture real screenshots (when the diff touches UI)

If the diff changes `*.tsx`/`*.jsx`/templates (a UI change), try to capture real screenshots instead of a placeholder — always prefer a real screenshot over `📸 TODO`.

**Preconditions:**
- Chrome DevTools MCP tools are available (`ToolSearch` for `mcp__chrome-devtools__*`, or already loaded). If the server won't start, check its `command` resolves — a bare `npx` fails when the MCP env's `PATH` lacks the Node install; use an absolute path.
- The repo has a known local-dev login (check memory for a reference like "local dev login" — username/password to authenticate the app before navigating).
- A dev server **serving the branch under review** — resolve it per Step 3.5.0, don't assume one is up.

If a precondition can't be met, fall back per the rule at the end of this step — and **name the failed precondition in the final report**, never fall back silently.

### Step 3.5.0 — Resolve a dev server for *this* worktree

A reachable `localhost:3000` proves nothing: it's often another worktree's server, so the screenshots would show the wrong branch.

1. **Identify the listener** on the expected port:
   ```bash
   PID=$(lsof -nP -iTCP:3000 -sTCP:LISTEN -t | head -1)
   [ -n "$PID" ] && lsof -a -p "$PID" -d cwd -Fn | sed -n 's/^n//p'   # its working dir
   ```
2. **Compare** that dir to `git rev-parse --show-toplevel`. Same → reuse it. Different → it belongs to another worktree or session.
3. **Never kill a server you didn't start** — a concurrent session is probably using it. Start your own on a free port instead (`3100`, `3200`, …), reading the dev script from `package.json` (`start`/`dev`):
   ```bash
   pnpm start -- --port 3100 --strictPort > /tmp/mr-devserver.log 2>&1 &
   ```
   Run it detached from the repo root, then poll until `curl -s -o /dev/null -w '%{http_code}' http://localhost:3100` returns `200` (give it up to ~60s; on timeout, read the log and fall back).
4. **Use the resolved port** for every navigation in the procedure below.
5. **Stop only a server this step started**, after the uploads are done. Leave a pre-existing one running.

**Procedure:**
1. **Log in** (if the app is behind auth): `new_page` to the app's login route, `fill` credentials, `click` submit, `take_snapshot` to confirm landing.
2. **Navigate** to each route the diff actually affects (derive from the ticket/component names — e.g. a Forecast component change → the Forecast tab route).
3. **Screenshot** each affected state with `take_screenshot(fullPage: true, filePath: ...)`. Chrome DevTools MCP enforces its own workspace-root restriction — save under a path inside the repo working tree (e.g. `.mr-screenshots/<name>.png`), **not** `/tmp` or an external scratchpad, or the write will be rejected.
4. **Capture one screenshot per distinct scenario the ticket/diff describes** (e.g. each of N described bugs/states), not just one generic "it works" shot.
5. **Upload each PNG to the host so it can be embedded in the description:**
   - **GitLab:** upload via the project's uploads endpoint, then use the returned `markdown` field's URL directly in the description:
     ```bash
     TOKEN=$(glab config get token --host gitlab.com)   # --host, not -h
     curl -s --request POST --header "PRIVATE-TOKEN: $TOKEN" \
       --form "file=@.mr-screenshots/<name>.png" \
       "https://gitlab.com/api/v4/projects/<url-encoded-namespace%2Frepo>/uploads"
     # → {"markdown":"![name](/uploads/<hash>/name.png)", ...} — use the url/markdown field
     ```
     (`glab api --field file=@path` does NOT do a multipart upload — it JSON-encodes the value. Use `curl` with `--form` directly.)
     **`401 Unauthorized` on a token that works for every other call → retry with `Authorization: Bearer $TOKEN`.** Some projects reject `PRIVATE-TOKEN` on the uploads endpoint specifically; the same token succeeds as a Bearer. Try `PRIVATE-TOKEN` first, fall back to Bearer, and only then treat it as a real auth failure.
   - **GitHub:** `gh` has no attachment upload, and a `blob/...?raw=true` link into a private repo shows only on the website, never in GitHub's mobile apps. If the user's instructions name a command that publishes files to a public image host, run it and embed what it prints: GitHub proxies those images, apps included. Otherwise fall back to `📸 TODO: add before merging` and say in the report that screenshots need attaching by hand. Never file an issue asking the user to drag a file in.
6. **Embed** the returned image URLs in the Screenshots section (see Step 4's narrative-walkthrough rule for ≥3 images — one short paragraph of *why this scenario is shown* before each image, referencing the specific behavior it demonstrates).
7. **Clean up:** delete the local `.mr-screenshots/` directory once uploaded (images now live on the host, not the repo). Before deleting, run `git status --porcelain` — if the files were staged by anything else, `git restore --staged` them first so the delete doesn't get bundled into an unrelated commit. Never commit screenshot files to the branch.

**If any precondition fails** (dev server couldn't be started, tool unavailable, no known login, diff is a pure refactor/backend/no visual surface): use the existing `📸 TODO: add before merging` or `N/A — no UI change` fallback — don't block the rest of the pipeline on this. **State which precondition failed and why in the final report** (e.g. "no screenshots: `mcp__chrome-devtools__*` unavailable"), so a silent `📸 TODO` is never mistaken for "the diff has no UI".

### Step 3.5.1: Record interaction clips (when a screenshot can't show it)

Record a clip when the change is an interaction a still image can't carry: focus moving, typing, a popover or menu opening, navigation between views, a keyboard path, an animation. Single-state UI changes still get a plain screenshot; video is the upgrade for interactions, not the new default. Only `playwright-cli` records (see `toolbox:browser-test` for the tool table); if it isn't installed, screenshot instead and say so in the report.

**Rules:** one interaction per clip, under ~15s, a `video-chapter` per step. When the behaviour should be unchanged (a refactor of an interactive component), record the same interaction **before** (on the base branch's server) and **after**, with the same steps.

```bash
S="-s=$(basename "$ROOT")"                       # named session, isolated from other repos
playwright-cli $S open "http://localhost:<port>/login"   # a session must be open before video-start
# log in here (fill/click): this browser shares nothing with the Chrome DevTools MCP one
playwright-cli $S goto "http://localhost:<port>/<route>"
playwright-cli $S video-start "$ROOT/.mr-screenshots/<name>.webm"  # WebM (VP8), frame fits 800x800 unless --size
playwright-cli $S video-show-actions             # callout naming each action, target highlighted
playwright-cli $S video-chapter "Open the menu"
playwright-cli $S snapshot                       # get element refs (e12, ...) for click/fill
playwright-cli $S click <ref>
playwright-cli $S press Tab
playwright-cli $S video-stop                     # prints the saved path
playwright-cli $S close
```

Without a filename, `video-start` writes `.playwright-cli/video-<timestamp>.webm` under the cwd, and every action also drops a snapshot `.yml` there: delete what the run created there along with `.mr-screenshots/`. A clip of this size is a few hundred KB.

**Attach:** GitLab takes `.webm`/`.mp4` through the same uploads endpoint and `curl --form` call as the PNGs (step 5 above). Embed the returned `markdown` field as is: `![name](/uploads/<hash>/name.webm)` renders as an inline player. GitHub plays only its own attachments inline, so on GitHub prefer a GIF of the clip as the embedded image, with the video linked under it: publish both through the user's image host command when there is one (it may make the GIF itself), otherwise note in the report that the clip needs dragging in by hand. Same cleanup rule as screenshots.

---

## Step 3.6: Map the ticket's verification to proof

A reviewer reads the ticket next to the PR. The most common reason a PR comes back is a check
the ticket asks for that the body never mentions, or proves with output older than the code.

1. **Read the ticket.** Fetch it from the tracker the key belongs to (Linear MCP `get_issue`,
   `gh issue view`, `glab issue view`), or use the text the user pasted. Find its verification:
   a section titled Verification, Acceptance criteria, How to verify, Test plan or Definition of
   done, or a fenced `proof` block. No ticket → write `No linked ticket` under Proof and move
   on. A ticket with no such section → write `No verification section in <KEY>` and move on.
2. **List every check it names**, one per line, in the ticket's own words. Nothing merged, nothing
   skipped because it looks obvious.
3. **Give each check one status:**
   - **Ran:** the commit it ran on (`git rev-parse --short HEAD` at run time), the exact command
     (or the steps, for a manual check) and its output, from the current head. Output from a run before the last commit that touches what the check covers is
     stale: rerun it, or the check is not `Ran`.
   - **After merge:** it can only run once merged or deployed. Name the command and when it runs.
   - **Left out:** this PR does not do that part. Say where it goes (another PR, a follow-up key).
4. **A check with no status stops the draft.** Run it if you can now; otherwise ask the user which
   status it gets. Never drop it from the list.
5. **The link word follows the list.** Any `After merge` or `Left out` line → the ticket is linked
   with a non-closing word (`Contributes to <KEY>`, `Part of <KEY>`), never Closes, Fixes or
   Resolves, in the title or anywhere in the body, since those close the ticket at merge. On an
   update, check the existing body for a closing word too.

On an update, redo this step when commits landed since the body's proof was written: a line that
was `Ran` at the old head is stale now.

---

## Step 4 — Generate or update

**Title:** `<type>(<scope>): <Description>` — Conventional-Commits type, scope = area, imperative, capitalized. Ticket id goes in the body, not the title.

**Description** (keep it tight — the reviewer reads diffs):
```markdown
## Why
[1–2 sentences. Problem solved. Link the ticket.]
## What
[Approach summary; the "how" only when non-obvious.]
## Decisions
[Optional — only real trade-offs, one line each.]
## Risks / Attention
[Optional — shared code, edge cases, temporary workarounds.]
## Proof
[Always present. One line per check from Step 3.6: `- ✅ Ran on <short sha>: <command> → <result>`; `- ⏭ After merge: <command>, <when>`; `- ➖ Left out: <part>, <where it goes>`. Raw output goes in a fenced block under its line, never as bare text: `mr-ship` checks this section with a script that reads every unfenced line starting with Ran.]
## Screenshots
[Always present.]

<sub>🤖 Drafted with <code>/create-or-update-mr</code></sub>
```

**The footer is part of the template, not optional.** The MR is authored by whoever owns the host token — the person who approved the description in Step 5 — and that authorship is right, because the *decision* to open it is theirs. The footer supplies the half a reviewer needs: that the prose was machine-drafted, so a confident-sounding "Decisions" section is read as a claim to check rather than a considered account. Fixed string, never reworded per MR. On an **update**, if the existing description already carries it, don't add a second one.

**Updating an existing description:** keep screenshots/user sections/bot sections; replace a `📸 TODO` only if you have real screenshots; regenerate stale Why/What from the diff (the diff is source of truth); show a diff-style preview of what changed vs preserved.

**Include:** the change↔problem link, real architecture decisions, risk flags, out-of-scope notes. **Skip:** per-file lists, obvious patterns, restating the ticket, boilerplate that doesn't apply.

**Screenshots:** prefer real images captured per Step 3.5, plus any clips from Step 3.5.1 next to the scenario they show; fall back to `📸 TODO: add before merging` only if a precondition there fails; for a pure refactor write `N/A — no UI change`. **When ≥3 screenshots, write a narrative walkthrough** grouped by scenario (a short paragraph explaining *why each scenario is shown* before each image), not an alt-text gallery.

---

## Step 5 — Present for validation
Always show the full title + description and wait for explicit approval (`yes` / `edit first`). Put any check from Step 3.6 still without a status at the top, as the question to answer first. For an existing PR/MR, show the old title alongside and what was preserved vs regenerated.

---

## Step 6 — Push

**Draft state:** new PRs/MRs default to **Draft**. An update keeps the current state: lift Draft (`gh pr ready`, `glab mr update --ready`) only when the user asks for it in this turn, since it pings the reviewers. No step here lifts it on its own.

**GitHub (`gh`):**
```bash
# create (draft by default)
gh pr create --base "$TARGET" --head "$BRANCH" --title "$TITLE" --body "$DESCRIPTION" --draft
# update — gh pr edit unconditionally queries repository.pullRequest.projectCards, a
# field GitHub retired; on some gh builds that aborts the whole mutation before writing
# and reports it as a routine "Projects (classic) is being deprecated" notice, so a title
# or body edit can silently write nothing. Use the REST route and read the value back.
REPO_NWO=$(gh repo view --json nameWithOwner -q .nameWithOwner)
PR_NUM=$(gh pr view "$BRANCH" --json number -q .number)
jq -n --arg t "$TITLE" --arg b "$DESCRIPTION" '{title:$t,body:$b}' \
  | gh api -X PATCH "repos/$REPO_NWO/pulls/$PR_NUM" --input - >/dev/null
gh pr view "$BRANCH" --json title,body -q '[.title,.body]|@tsv'   # confirm the write landed
```

**GitLab (`glab`):**
```bash
# create — Draft via the "Draft: " title prefix
glab mr create --source-branch "$BRANCH" --target-branch "$TARGET" --title "Draft: $TITLE" --description "$DESCRIPTION" --no-editor
# update — pass --draft OR --ready EXPLICITLY (omitting both flips a Draft MR to Ready when the title has no "Draft: " prefix); strip any "Draft: " prefix from $TITLE first
glab mr update "$MR_IID" --title "$TITLE" --description "$DESCRIPTION" --draft   # --ready only if it is already Ready
```

After pushing: show the URL; if the screenshots section still has the TODO placeholder, say **which Step 3.5 precondition failed** and remind to add them before requesting review.

---

## Error handling
| Condition | Action |
|-----------|--------|
| CLI not authenticated | STOP — `gh auth login` / `glab auth login` |
| No commits ahead of base | STOP — nothing to describe |
| No ticket id and repo uses one | WARN — generate without it, note in output |
| A ticket check has no Ran / After merge / Left out status | STOP the draft: run it, or ask the user which status it gets |
| `After merge` or `Left out` line with a closing keyword | Replace the keyword with `Contributes to <KEY>` |
| create fails | Show error — usually branch not pushed, or a PR/MR already exists (→ update flow) |
