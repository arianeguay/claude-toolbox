---
name: issues-candidate
description: Use at the end of a task to surface follow-up work worth filing as tracker issues — deferrals, out-of-scope findings, TODOs added, test/doc gaps, adjacent bugs left alone. Presents a triage table, waits for approval, then files the approved ones with full metadata. Triggers - "issue candidates", "what should I file", "any follow-ups to track", "issues possible", or right after finishing a task/MR.
user-invocable: true
metadata:
  toolbox-tested-with: "claude-opus-5-5"
  toolbox-tested-on: "pending"
---

# Issues Candidate

End-of-task sweep for work that should become a tracker issue instead of dying in the conversation. **Collect candidates → filter → dedup against the tracker → triage table → wait for approval → file with full metadata.**

The method is host-agnostic; the exact create calls live in the matching tracker file.

**Tracker detection, in order — a tracker MCP always wins over the git remote.** A GitHub/GitLab remote proves where the *code* lives, not where the *backlog* lives; those are routinely different, and checking the remote first files issues in the wrong place with no warning.

1. **Check available tools first.** Look for an already-configured tracker MCP/CLI — tool names prefixed `mcp__*Linear*`, `mcp__*Jira*`, or similar. Found one → that's `HOST`, use its `trackers/<name>.md`. Stop here; do not also check the git remote.
2. **Only if no tracker MCP/CLI is configured**, fall back to the git remote host:
   ```bash
   case "$(git remote get-url origin 2>/dev/null)" in *github*) HOST=github;; *gitlab*) HOST=gitlab;; esac
   ```

Read `trackers/linear.md`, `trackers/github.md` or `trackers/gitlab.md` for the create/search calls wherever a step says *(see tracker file)*. No tracker reachable → copy-paste fallback (Step 7).

## When to Use
- `/issues-candidate`, or after finishing a task / before opening an MR/PR
- Asked "what follow-ups should I file", "anything to track"

**Don't use** when: mid-task (wait until the work is done), the session was a one-off lookup, or already run once this session.

---

## Step 1 — Survey

Set `TRUNK`, then `BASE` (the PR/MR target, else the trunk), with the two blocks in
`../start-issue/base.md`, then:

```bash
git log --oneline "origin/$BASE..HEAD"
git diff "origin/$BASE...HEAD" --stat
git diff "origin/$BASE...HEAD"   # read it; the diff is where half the candidates hide
```

Then re-read the conversation for anything deferred, cut, or noticed-but-not-fixed.

---

## Step 2 — Candidate sources (explicit criteria, not feel)

A candidate must come from one of these. If it doesn't, it's not a candidate.

| # | Source | Concrete signal |
|---|--------|-----------------|
| 1 | **Deferral** | User or you said "later", "out of scope", "not now", "separate issue", "another task" |
| 2 | **Scope cut** | Work the task implied that you deliberately didn't do — name what was dropped |
| 3 | **TODO/FIXME added** | New `TODO`/`FIXME`/`XXX`/`HACK` in the diff with no tracker reference |
| 4 | **Disabled test** | New `skip`/`xfail`/`.only`/`it.skip`/commented-out assertion in the diff |
| 5 | **Adjacent bug** | A real defect you read past because it wasn't the task |
| 6 | **Missing coverage** | New behavior in the diff with no test exercising it |
| 7 | **Doc drift** | The diff invalidates a claim in a README / `CLAUDE.md` / `AGENTS.md` you didn't update |
| 8 | **Blocked-on** | A fix that needs an upstream/kernel/other-repo change first |
| 9 | **Upstream skill output** | A `📋 Tracker issue` recommendation from `review-comments-resolver`, `smallest-footprint`, `mechanical-checks`, `context-validator`, `comment-audit` |
| 10 | **Workaround shipped** | Code that papers over a root cause you chose not to touch |

---

## Step 3 — Filter (drop ruthlessly)

Drop a candidate if any holds:

- **Already filed** — search the tracker before proposing *(see tracker file)*. Cite the existing key instead. A candidate that replaces an open issue (a narrower or earlier route to the same proof) is filed with that issue marked Duplicate of it in the same pass *(see tracker file, Mark a duplicate)*, never "supersedes X" in prose alone: the old one stays in the queue and the next triage finds two. Measured 2026-12-14: HOM-2674 said it superseded HOM-2669, which sat in triage until a triage pass closed it.
- **Leaks into a public repo** — a candidate that edits a repo's docs, code or comments names nothing that repo's readers cannot see or install. Read the repo's visibility (`gh repo view <owner/name> --json visibility`, or on GitLab `glab repo view <group/name> -F json`, field `visibility`) before writing the body; for a public repo, name the generic need, or put the instruction in the user's private rules instead. Measured 2026-12-14: HOM-2670 asked a public repo's `CLAUDE.md` to name a private launcher script, while the user's private rules already said the same thing.
- **Premise contradicted** — a title search catches a duplicate, not an older open issue that already records a fact the candidate gets wrong. Before a candidate's body says where something is, why it is that way or what should be done, run the same search again on the *entities* it is about: each machine or service name, its other names (old hostnames, nicknames) and its address. Read every open hit, then cite the fact it records and fix the candidate's premises, or drop the candidate if that issue already covers it. Measured 2026-09-28: STU-1777 proposed moving hades "back to Lau's place", while STU-788, open for six weeks, said it was going to Ariane's parents. "offsite backup hades LAN" could not reach "Déploiement physique Pi3 — chez les parents": other language, the machine's old name, no shared noun. A search on `Pi3` returns it first.
- **Refuted by a one-minute check** — before a candidate survives on a claim about the code (a `bug`, or a refactor premised on "X still renders Y" or "two copies will drift"), name the cheapest check that would show its premise is not true, run it, and put the result in its Evidence. For a code path: does anything still call it (`git grep` the route or symbol, or hit the live site)? For a fault on one host: did its siblings show the same symptom at the same moment (`journalctl --list-boots` on each)? Refuted means drop it, or rewrite it as the smaller thing that is actually true. Measured 2026-10-13: HOM-697 asked to verify a mail domain for a contact form whose route nothing had called since May, and HOM-636 filed an "unexplained crash" on apollon when all four hosts had lost power within 26 seconds of each other. The first check disproved both. Measured 2026-12-14: a refactor issue asked to swap a demo's own console for the shared one "before the two copies drift", but no page imported the demo's copy; one `git grep` would have turned a 2-point swap into a 1-point deletion.
- **Done in this task** — the diff already handles it.
- **Done on the trunk since the branch point** — a candidate seen on a long-lived branch may already be fixed on the trunk. Before proposing it, read the trunk's version of the file (`git show origin/<trunk>:<path>`) or `git log <branch-point>..origin/<trunk> -- <path>`. Measured 2026-11-06: GRA-4048 asked for a CSRF token in an agent's cookie jar, filed and canceled the same day, since a trunk commit made after the branch point already wrote it.
- **No trigger** — "improve X", "consider Y", "maybe refactor Z" with no concrete symptom or reader/user impact. A wish is not an issue.
- **Speculative** — depends on a future that isn't scheduled.
- **Taste-only refactor** — no bug, no cost, just a different shape you'd prefer.
- **Belongs in this MR** — small, in scope, cheaper to fix now. Say so; don't file it.
- **Solvable here** — the candidate asks another repo or team (backend, upstream service, another layer) for a change, but this repo could do it with what it already receives. Filing elsewhere is the last resort: before proposing one, read the response type, a live response if one is reachable, and any sibling code already rendering the same data, and name what you checked in the candidate's Evidence. Data already there → it's an issue for this repo, or nothing. Measured 2026-10-05: a backend issue asked for translatable change kinds that the frontend already received as structured fields, and already rendered translated on a neighbouring screen; it was canceled minutes after filing.

Cap the proposal at **~6 candidates**. More than that means the bar was too low — re-filter.

---

## Step 4 — Draft each survivor

**First: does this environment already own issue drafting?** Check the available-skills list for a project- or user-level issue-creation skill (e.g. `linear-issue-creator`, `file-bug`, a repo's own `new-ticket`). If one exists, **it owns the title, the body shape and the provenance footer** — draft through it rather than with the template below, and pass it the Title / Type / Priority / Estimate / Evidence / Relations / Labels you worked out here. Those skills encode team conventions this one can't know: forbidden sections, required label groups, tone, the house body headings. Reinventing the body next to a skill that already defines it is how two ticket formats end up in one backlog.

Nothing like that installed → draft with the template below, and end each body with the footer in Step 6.

Per candidate, work out and record:

- **Title** — imperative, names the observable problem, not the fix's shape
- **Type** — `bug` (something is wrong now) vs feature/refactor/chore (nothing broken)
- **Priority** — never "none"; justify in one clause
- **Estimate** — always set, rough is fine
- **Due date** — not a deadline: the earliest date the issue is actually workable (a wait-out condition clears, a floor/cooldown expires, a scheduled event happens first). If a candidate is blocked on time passing rather than blocked on other work, compute that date and put it in the tracker's due-date field at creation *(see tracker file)* — it's what tells a future pass when to pick the issue up. No such gate → leave it unset; don't invent one to fill the field.
- **Evidence** — `file:line` from the diff, or the conversation moment it surfaced. A fact about a host (a path, device, mount point or disk) is evidence too: resolve it before writing it (`ls -ld`, `readlink -f`, `df`, `findmnt`), or mark it inline as unverified. An unresolved one reads exactly like a measured one. Measured 2026-09-20: STU-1509 built its priority on the wear counters of the system SSD, while `/var/lib/docker` was a symlink to a spinning disk.
- **Body** — symptom · where · why it's out of scope here · what a fix involves
- **Proof the closing pass can read**: when the workspace runs an unattended closing pass (a scheduled agent that closes an issue only by running its written proof, read-only), check each host-side command in the proof before filing: it must run directly on the host that runs the pass, or through a verb that exists in the target host's gate script (the `*-gate.sh` forced command in the ops checkout). Read the script; a shell on the target or a verb nobody wrote does not count. Neither holds → rewrite the proof, or say in the body which read verb is missing. Measured 2026-11-05: a rough keyword sort of the pass's last 30 logs put 106 of its 256 "open" lines in reasons like "no read verb" or "cannot read this". Those issues wait for a human, and the pass spends its cap rereading them.
- **Personal data** — a repro that involves a real person, organization, mailbox or message is written with invented values (`Marie Exemple`, `2026-01-15T10:00Z`) or the anonymizer's tokens (`PERSON_3`), never the real ones. The agent that builds the issue copies its body into tests and commits, and on a public repo those outlive any squash. Measured 2026-11-03: two PRs on a public repo shipped a real sender name and a real team name taken from issue text (STU-2077).
- **Relations** — encode ordering as `blockedBy`, never as prose in the body
- **Labels / project / cycle** — per the repo's own conventions (check `CLAUDE.md`/`AGENTS.md` for required label groups; on some repos every issue needs an execution-environment label)
- **Labels that hand the issue to an agent**: the user's global instructions (`~/.claude/CLAUDE.md` and the files it imports) can define workspace labels on top of the repo's: an execution host, a delegation, a label that lets an agent build the issue unattended. Read those rules and each such label's own description (`list_issue_labels`), and decide it per candidate: add it when every criterion holds, leave it off and name the failing criterion when one does not. Never leave it off by default: an issue delegated to an agent without it waits for a human that nobody told. Measured 2026-12-03: 72 open issues were delegated to an agent and 6 carried the label that lets it start them.

Recommendation per candidate:
- `📋 File` — real, out of scope here, worth a tracker row
- `🔧 Fix now` — small enough that filing costs more than fixing
- `🗑️ Drop` — failed a Step 3 filter (state which)
- `❓ Ask` — you can't tell if it's in scope without the user's intent

---

## Step 5 — Triage table

```
Found {N} candidate(s) from this task ({branch} · {N} commits):

1. 📋 File — 🐛 bug — P2 · E2
   Title: Lead paragraph dropped when a cut file has no heading
   From: TODO added (src/parse.py:212)
   → Real defect, pre-existing, needs its own fixture corpus
   blockedBy: —

2. 🔧 Fix now — refactor — P4 · E1
   Title: Dedup the two path-derivation helpers
   From: scope cut
   → 6 lines, in scope; filing costs more than fixing

3. ❓ Ask — feature — P3 · E3
   Title: Series hub needs a per-tome arc paragraph
   From: deferral ("later" — mid-session)
   → Unclear if this was cut for this cycle or dropped for good

── Not filing ──────────────────────────────────────────────
- Retry logic on the export step — already filed as {KEY}
- "Consider caching the registry" — no trigger, speculative

Default if you say "go": file 📋 with full metadata, apply 🔧, drop 🗑️, ask ❓.
```

Always print the **Not filing** section, even when empty — it shows the filter ran and lets the user override.

<!-- compense: claude-opus-5-5 — moved the list into the AskUserQuestion dialog, or never showed it (2026-12) -->
**Then end your turn on the table.** Print the whole table as your reply text and close with one line: `go · file all · pick <numbers> · skip all`. Don't call `AskUserQuestion` here, and don't move the table or any candidate into a question: some surfaces show only the question dialog, so the list either gets crammed into the question or never reaches the user. Nothing is filed until the user answers.

---

## Step 6 — Execute

**6A — File `📋`:** if Step 4 found an issue-creation skill, hand each candidate to it and let it file — don't duplicate the create call. Otherwise create each via the tracker *(see tracker file)* with every field from Step 4 — title, body, type/labels, priority, estimate, relations. An issue missing priority, estimate or labels is incomplete; fill them at creation, don't defer.

**6B — Apply `🔧`:** make the fix, run the repo's checks on touched files, report.

Before committing to the task's branch, read its PR/MR state (`gh pr view <n> --json state` / `glab mr view <n> -F json`). Merged or closed → cut a new branch from the trunk and open a new PR/MR for the fixes; never push to the merged branch. The triage table waits on the user, and they may merge in that pause. Observed 2026-10-27 (GRA-3862): the MR merged while the table was open, and the fix push recreated its deleted branch.

**6C — Resolve `❓`:** ask the user the one question that decides it, then treat as `📋` or `🗑️`.

**6D — Cross-reference:** if a filed issue corresponds to a `TODO`/`FIXME` in the diff, edit the comment to carry the issue key. A TODO without a key is what this skill exists to stop.

**6F — Sign what you post.** End every body and comment this skill writes itself — a 6A issue drafted from Step 4's template, a 6E closing comment, a Step 7 copy-paste block — with this footer, verbatim as the last line:

```markdown

---

*🤖 Drafted with `/issues-candidate`*
```

The row is authored by whoever owns the tracker token, normally the human who approved the triage table, and that is correct: the *decision* to file is theirs. The footer adds the half a later reader needs — that the prose was machine-drafted — so nobody has to guess whether a terse body was considered or auto-generated. Fixed string, never reworded per issue; that is what makes it skimmable and greppable across a backlog. Plain markdown, not HTML: Linear escapes `<sub>`/`<code>` and prints the tags literally. When Step 4 delegated to an issue-creation skill, **that** skill's footer applies instead — don't stack two.

**6E — Close an existing issue (only if the session actually answered it):** post the evidence as a comment first, quoting the issue's acceptance criteria and answering each one explicitly — including "not addressed". Writing that comment is what exposes a criterion with no evidence behind it. Only then set the state, and only if every criterion is met. A finding that came out of the same investigation is not automatically the finding the issue asked for; adjacent evidence closes nothing. Partial evidence means the comment stands and the issue stays open.

---

## Step 7 — No tracker reachable

Output each candidate as a copy-paste-ready block — title, body, labels, priority, estimate, relations — and say plainly that nothing was filed.

---

## Step 8 — Report

```
── Filed ───────────────────────────────────────────────────
  📋 {KEY} — {title}  (P2 · E2 · bug)
  📋 {KEY} — {title}  (P3 · E1)
  🔧 1 fixed in-branch (2 files, checks pass)
  🗑️ 2 dropped (1 already filed, 1 speculative)
  ✏️  1 TODO annotated with its issue key
```

---

## Rules

- **Never file without approval.** The table is the deliverable; filing is the follow-up.
- **Dedup before proposing, not after filing.** A duplicate issue is worse than a missing one.
- **Every candidate cites its source row from Step 2.** No row = it's a wish, drop it.
- **A clean task that yields 0 candidates is a successful run.** Don't pad to look thorough.
- **Priority and estimate are never blank.** "I don't know" resolves to the repo's own default, stated out loud.
- **Don't file the task you just did.** Only what it left behind.

---

## Error handling

| Condition | Action |
|-----------|--------|
| Not a git repo / no commits vs base | Fall back to the conversation only; say so |
| Tracker CLI/MCP unauthenticated | STOP — report the auth command, offer Step 7 |
| Tracker search fails | WARN — propose anyway, flag dedup as unverified |
| No candidates survive the filter | DONE — report all-clear with the dropped list |
| Team/project id required and ambiguous | ASK — don't guess the destination |
