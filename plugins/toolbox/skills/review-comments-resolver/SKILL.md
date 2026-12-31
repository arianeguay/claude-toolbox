---
name: review-comments-resolver
description: Use to resolve unaddressed review comments on a PR/MR — from human reviewers and bots (CodeRabbit, Cursor Bugbot). Triggers - "fix review comments", "resolve PR/MR feedback", "handle the bot review", "fix coderabbit/bugbot findings", or to process pending code review.
user-invocable: true
metadata:
  toolbox-tested-with: "claude-opus-5-5"
  toolbox-tested-on: "pending"
---

# Review Comments Resolver

Process all unresolved review comments on a PR/MR. **Collect every source → triage together (role-weighted) → fix approved → verify → reply + resolve.** This file is the method (identical on every host); the exact API calls live in the matching provider file.

```bash
case "$(git remote get-url origin)" in *github*) HOST=github;; *gitlab*) HOST=gitlab;; esac
# Read providers/$HOST.md — it has the full worked flow for: detect PR/MR · list inline+general
# comments · await in-progress bots · reply to a thread · resolve a thread.
```
For every step below that says *(see provider file)*, use the calls in `providers/$HOST.md`.

## When to Use
- `/review-comments-resolver` or `… <PR/MR_NUMBER>`
- Asked to fix review comments / handle bot or human findings

---

## Step 1 — Detect the PR/MR
Detect the PR/MR for the current branch *(see provider file)*. If none, STOP — ask for the number.

---

## Step 2 — Wait for in-progress bot reviews

A review in flight = incomplete findings. Detect active bots and poll (every 30s, ~5–10 min max) until done, then proceed. If no bots are present, skip.

- **CodeRabbit** — done when its summary comment exists (body contains `summarize by coderabbit.ai`) and no longer carries `review in progress`. CodeRabbit edits that one comment in place on every push, so after its first review the summary marker is always there, even while a new review runs (MR !2268, 2026-12-16: a finding landed 15 min after the summary existed).
- **Cursor Bugbot** — has an in-progress signal per host.

The author patterns and the await signals differ per host *(see provider file)*.

---

## Step 3 — Collect all unresolved comments

**Record the remote head SHA first**, before listing anything *(see provider file)*: Steps 6 and 7 compare against it to see whether the branch moved.

Collect four categories, **including both inline (has a file/line) and general (no position) comments** — humans often leave feedback as general comments; missing those is a critical gap.

- **A. Human** — author is not a bot; unresolved threads, plus standalone general comments (no thread to resolve, so reply but never resolve).
- **B. Bugbot** — Cursor bot author; inline; unresolved.
- **C. CodeRabbit** — CodeRabbit author; inline; unresolved. Also read its **summary comment** (don't treat as a finding) to pull nitpicks lacking an inline note (mark `[nitpick]`).
- **D. Review bodies** (GitHub): a review that requests changes, from a human or a bot, can carry every finding in its body and none inline. Neither threads nor general comments contain it, so a changes-requested review with no thread reads as all-clear unless the reviews are listed too *(see provider file)*. Each numbered point is a finding, position `(review body)`.

Capture per finding: file + line (or `(general comment)` / `(review body)`), body, author, the **thread/discussion id** (needed to reply + resolve in Step 8; a review body has none), and the **review it belongs to** (the claim in Step 6 sits there, see `claim.md`). If nothing unresolved → DONE, report all-clear.

**Leave out a review someone else already claimed.** Read each review's 👀 now (`claim.md`): one held by another actor keeps its findings out of the table, which lists it below as `held by <login>`. Its fix is theirs.

---

## Step 4 — Analyse each finding (role-weighted)

**Read the actual code** at each finding (use the file reader, not `sed`/`cat`) and form an independent opinion. Source weight changes the default treatment:

| Source | Default treatment |
|--------|-------------------|
| 🤖 Bot (CodeRabbit / Bugbot) | Judge independently; dismiss false positives freely — bots flag patterns, not intent. |
| 👤 Peer | Read, judge, push back on style with rationale. Equal-level discussion. |
| 👤 Lead (domain owner) | Authoritative on their domain; clarify rather than silently dismiss. |
| 👤 Architect / CTO / project owner | Near-authoritative; don't dismiss without strong evidence; frame disagreement as a question. |
| 👤 Domain expert (backend/algorithm/product) | Authoritative on their domain, not on UI/style. |

**Configure the name→role mapping for your team** (e.g. in the repo's `CLAUDE.md`/`AGENTS.md`). Unknown human → treat as peer. If you have a `receiving-code-review` skill, apply its rigor (verify before agreeing *or* disagreeing).

**Recommendation per finding:**
- `✅ Fix now` — real issue, straightforward, belongs in this PR/MR
- `📋 Tracker issue` — valid but out of scope (refactor, broader test coverage, architectural)
- `🗑️ Dismiss` — false positive, already handled, or nitpick not worth the noise
- `❓ Clarify with reviewer` — high-weight human feedback you'd otherwise dismiss but whose intent may be load-bearing. **Draft a question instead of silently dismissing.** This avoids both failure modes: implementing senior feedback blindly, and silently ignoring it.

Be direct and opinionated — one-line reason, no hedging.

---

## Step 5 — Unified triage table

```
Found {N} unresolved comment(s) on #{id} "{title}":

1. ✅ Fix now — 👤 Alice (peer) — src/Foo.tsx:55
   Prefer early return to reduce nesting
   → Legit, cleaner

2. 🗑️ Dismiss — 🤖 CodeRabbit 🟡 — src/Foo.tsx:88
   Redundant type assertion
   → Already typed upstream, false positive

3. ❓ Clarify — 👤 Sam (CTO) — (general comment)
   "Should this go through the queue?"
   → I'd keep it sync; intent may differ — ask
```
Per finding: `{rec} — {icon + name (role)} {severity?} — {file:line | (general comment)}` / comment summary / `→` honest take.

Summary + `Default if you say "go": fix ✅, file 📋 in the tracker, post the replies to bots for 🗑️, 📋 and review bodies, draft replies to humans and questions for ❓.`

<!-- compense: claude-opus-5-5 — moved the list into the AskUserQuestion dialog, or never showed it (2026-12) -->
**Then end your turn on the table.** Print the whole table as your reply text and close with this exact line, as plain text with no backticks or bold: `go · fix all · pick <numbers> · skip all`. Don't call `AskUserQuestion` here, and don't move the table or any finding into a question: some surfaces show only the question dialog, so the list either gets crammed into the question or never reaches the user. Nothing runs until the user answers.

---

## Step 6 — Execute

**Read the PR/MR's live state before the first claim** *(see provider file)*. An approved PR/MR can merge while the user reads the table: merged or closed → stop, claim nothing, fix nothing, and report it, naming the fixes as a follow-up on a new branch. Step 7's push check would catch it only after the fixes, and any proof run for them, were spent (claude-toolbox#123, 2026-12-31).

**Fetch the PR/MR's branch before the first fix.** Compare its remote head to the SHA Step 3 recorded: a bot that repairs rejected PRs, or another session, can push while the user reads the table. A head that moved → read the new commits (`git log -p <recorded>..<new head>`), bring the local branch up to them, and make the new head the recorded one. A finding they already fix becomes `🗑️ Dismiss` (already fixed), so Step 8 still replies to it and resolves it; fix the others on top.

**6A — Fix `✅`, one review at a time, claim first.** For each review that has a `✅` finding, in this order:

1. **Claim it.** Read its 👀 again and add yours (`claim.md`). Held by another actor since Step 3 → drop its findings from this run, say who holds it, go to the next review.
2. **Check the claim landed.** The add returned without error (or the line the user named in its place was written). A claim that did not land → fix nothing on that review and report why.
3. **Only then edit.** Read the code (inline → file/line; general → infer the area, search if needed), apply the fix per repo conventions, report each.

The claim is the first write of a review, never a bookkeeping step after its fixes: a fixer that edits first and claims after has already raced the other actor.

**6B — `📋` tracker issues:** create via the tracker's CLI/MCP if available, else output a copy-paste-ready issue (title, finding, file:line, source, one-paragraph analysis, label). End the issue body with the same footer Step 8C defines, so a filed issue carries its provenance as visibly as a thread reply does.
**6C — `❓` clarify:** draft a non-adversarial question ("I read this as X because [code reason] — was your intent X or Y? Happy to do either."). Show the user; they choose **send as-is** / **edit + send** / **override→fix** / **override→dismiss**. Post as a thread reply; **do not resolve** (keep open for the reply). Never silently dismiss a `❓`.

---

## Step 7 — Verify, commit, push
Run the repo's own checks on touched files (detect: `npm run check`/`type-check`/test, `ruff`/`mypy`/`pytest`, etc.). If a fix breaks a check: correct, re-run once; if still failing, report and let the user decide. **Never commit broken code.**

Then commit the fixes (one commit per logical fix) and push to the PR/MR's branch, after reading its live state: merged or closed means stop and report. Fetch once more: a head that moved since the recorded SHA → rebase the local fix commits onto it, `git rebase --skip` each one the new commits already cover (its finding becomes already fixed), rerun the checks, then push. A fix that edits the PR/MR description starts from the live one, re-read right before the write, never from a saved draft: whoever pushed may have rewritten it. Step 8 resolves a fixed thread only once the push landed (local `HEAD` equals the remote branch head).

---

## Step 8 — Reply + resolve processed threads

**"go" in Step 5 covers the replies to bots.** It approves the fixes, the push, and posting every reply this step addresses to a bot reviewer (CodeRabbit, Bugbot, a repo's own `[bot]` reviewer): 8A rationales and the 8D answer, then resolving those threads. The triage table already showed each verdict and its reason; a finding Step 6 turned into "already fixed" is covered too, since its reply only names the commit. **A reply to a human still shows first:** print each one under its thread, footer included, end the turn, and post it on the user's yes with their edits. Only a `pick` or an edited verdict narrows "go". `❓` questions still go through 6C. A `🗑️` or `📋` thread is resolved only after its reply is posted.

**8A — comment FIRST on every `🗑️ Dismiss` and `📋 Tracker` thread**, before resolving — reviewers deserve the rationale; silent resolution is disrespectful and unauditable.
- Dismiss (already fixed) — "Already fixed — {what changed}."
- Dismiss (false positive) — "False positive — {why it doesn't apply}."
- Dismiss (nitpick) — "Nitpick — {why not worth addressing}."
- Tracker — "Deferred to {ISSUE}: out of scope for this PR/MR — {what the fix involves}."

**8B — resolve** every processed thread (`✅` fixed, `🗑️` triaged+commented, `📋` captured+commented), across all sources. **Do NOT resolve `❓ Clarify` threads** — they stay open for the reviewer's reply. Don't resolve threads not processed this session.

**CodeRabbit threads are the exception: never resolve them by hand.** CodeRabbit approves the PR/MR once its own findings are resolved, and repos that require that approval gate on CodeRabbit resolving them itself; a hand-resolved thread gets reopened by the gate (seen on GitLab: "only CodeRabbit may resolve its own findings"). Don't `@coderabbitai` inside the thread either: CodeRabbit resolves, *then* posts its answer in the same thread, and on GitLab any new note reopens a resolved discussion, so it undoes itself. Instead:
1. Post the 8A rationale in each dismissed/deferred CodeRabbit thread **without** mentioning `@coderabbitai` (a mention makes it answer in-thread).
2. Once every CodeRabbit finding is handled, list the unresolved threads again and check the summary no longer says `review in progress`: the request resolves every CodeRabbit thread, including one that landed after Step 3 and was never triaged (MR !2268, 2026-12-16: a finding posted 24 s before the request was closed unread). A CodeRabbit thread not triaged this session sends the run back to Step 4 for it; a summary still saying `review in progress` means poll as in Step 2, then list the threads again. Only once both checks come back clean, post **one general PR/MR comment** (not a thread reply): `@coderabbitai resolve`. It resolves all its threads and answers in that general comment, so nothing lands back in a thread.
3. On GitLab, CodeRabbit's "Action performed" reply turns that general comment into a thread of its own, which is open. It's your thread, not a CodeRabbit finding, so resolve it by hand (the gate leaves it alone).
4. Wait for its answer before concluding anything: on GitLab it took 11 minutes (MR !2114, 2026-11-20). Allow ~15 min, never post a second request (it answers each one), and report the threads as pending rather than ignored. Once it answers, poll the threads for ~1 min to confirm none reopened.

**8C — sign every posted reply.** Append this footer, verbatim, as the last line of each thread reply (8A dismissals, 8B tracker notes, and 6C clarify questions alike):

```markdown

<sub>🤖 Triaged with <code>/review-comments-resolver</code></sub>
```

The note is authored by whoever owns the host token — normally the human running this skill, since they approved each verdict and its reason in the triage table, and read every reply to a human before it posted. That authorship is correct and worth keeping: the *decision* is theirs. The footer supplies the other half a reviewer needs — that the prose was machine-drafted — so nobody has to guess whether a dismissal was considered or auto-generated. Don't drop it to save a line, and don't reword it per reply; a fixed string is what makes it skimmable and greppable across an MR.

Do **not** substitute a bot identity for the footer unless the user explicitly asks. Posting as a separate bot account (a GitLab group/project access token, a GitHub App) moves authorship off the person who approved each call, which reads as "a bot decided this" and is less true. If the user does want that, it is a token swap, not a skill change: scope the alternate token to the reply/resolve calls only (`GITLAB_TOKEN=$BOT_TOKEN glab api …`) so PR/MR creation stays under their own identity, and keep the secret out of committed config — a keychain entry read at call time, never `settings.json` env.

**8D: answer a review body in one general comment.** It has no thread to reply in or resolve: post one PR comment that takes its points in the reviewer's order, each with its outcome (fixed in `<sha>`, deferred to `<ISSUE>`, or why it is dismissed), signed as in 8C. Some reviewer bots read only comments addressed to them and ignore every other one, so a plain answer is never seen and no new review follows. When the repo's `CLAUDE.md`/`AGENTS.md` names such a bot and the words it answers to, open the comment with them; when it names none and the bot's review gives no hint, say in the report that the bot may not read the answer.

Report: `Resolved {N} thread(s) ({Y} Bugbot, {Z} human); answered {R} review bod(ies); handed {X} back to CodeRabbit to resolve.`

---

## Provider mechanics

The exact API calls — detect PR/MR, list inline + general comments, await in-progress bots, reply to a thread, resolve a thread — live in the provider file for the detected host:

- **`providers/github.md`** — `gh` + GraphQL review threads (resolution is GraphQL-only; REST comment id ≠ thread id).
- **`providers/gitlab.md`** — `glab` REST discussions (page loop, `/notes` only as a count check).

Read the one matching `$HOST` and use its worked flow wherever a step says *(see provider file)*.

---

## Error handling
| Condition | Action |
|-----------|--------|
| No PR/MR for branch | STOP — provide the number |
| CLI not authenticated | STOP — `gh auth login` / `glab auth login` |
| No unresolved comments | DONE — all-clear |
| Review held by another actor's 👀 | SKIP that review — report `held by <login>` |
| Bot poll timeout | WARN — proceed with what's found so far |
| Ambiguous human comment | ASK — clarify before fixing |
| Verify fails after retry | WARN — report, don't commit |
