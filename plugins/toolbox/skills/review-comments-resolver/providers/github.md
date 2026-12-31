# Provider mechanics — GitHub (`gh`)

On GitHub, **resolution state lives only in GraphQL review threads** — the REST review-comment id is *not* the thread id. List with REST for convenience, but use GraphQL to know what's unresolved and to resolve.

```bash
OWNER_REPO=$(gh repo view --json owner,name -q '.owner.login + "/" + .name')
OWNER=${OWNER_REPO%/*}; REPO=${OWNER_REPO#*/}
PR=$(gh pr view "${PR_NUMBER:-$(git branch --show-current)}" --json number -q .number)   # PR_NUMBER = the skill argument, if given
```

## Detect the PR
```bash
gh pr view "$PR" --json number,title,url,isDraft
```

## Record the head (Step 3)
```bash
RECORDED_HEAD=$(gh pr view "$PR" --json headRefOid -q .headRefOid)
```

## Read the live state (Step 6)
```bash
gh pr view "$PR" --json state,mergedAt -q '.state + " " + (.mergedAt // "")'   # OPEN, MERGED or CLOSED
```

## List comments
```bash
# Inline review comments (REST) — file/line/body/author/in_reply_to_id
gh api "repos/$OWNER/$REPO/pulls/$PR/comments" --paginate
# General PR comments (issue comments) — body/author, no position
gh api "repos/$OWNER/$REPO/issues/$PR/comments" --paginate
```

## Unresolved threads + mapping (GraphQL — source of truth)
```bash
gh api graphql -F owner="$OWNER" -F repo="$REPO" -F pr="$PR" -f query='
query($owner:String!,$repo:String!,$pr:Int!){
  repository(owner:$owner,name:$repo){ pullRequest(number:$pr){
    reviewThreads(first:100){ nodes{
      id isResolved isOutdated
      comments(first:50){ nodes{ databaseId author{login} path line body pullRequestReview{ id } } }
    }}}}}'
```
Each `node.id` is the **thread id** (for reply + resolve); the first comment's `pullRequestReview.id` is the review to claim (`claim.md`). Take threads where `isResolved == false`. Map a REST comment to its thread via the shared `databaseId` in the thread's `comments`.

## Review bodies (findings with no thread)
A reviewer can put its findings in the body of a review rather than in inline comments; neither the threads nor the issue comments above contain that body. List the reviews still standing: each reviewer's latest decisive review when it requests changes, plus any commented review with a body on the current head.
```bash
HEAD=$(gh pr view "$PR" --json headRefOid -q .headRefOid)
gh api "repos/$OWNER/$REPO/pulls/$PR/reviews" --paginate | jq -s --arg head "$HEAD" '
  add
  | (map(select(.state == "APPROVED" or .state == "CHANGES_REQUESTED"))
     | group_by(.user.login) | map(last | select(.state == "CHANGES_REQUESTED"))) as $blocking
  | map(select(.state == "COMMENTED" and .commit_id == $head and (.body // "") != "")) as $notes
  | ($blocking + $notes) | unique_by(.id) | .[]
  | {id, node_id, user: .user.login, state, commit: .commit_id[0:7], body}'
```
`--paginate` prints one array per page, hence `jq -s add`. Skip CodeRabbit's and Bugbot's own review bodies here: they summarise their inline findings. Each numbered point of a remaining body is one finding, `(review body)` as its position. A review body has no thread: answer it with one general comment (`gh pr comment`) taking its points in order, and resolve nothing. Never dismiss the review itself: that is the reviewer's to withdraw, or a new review's to replace.

## Identify bots (by `author.login`)
- **CodeRabbit** — `coderabbitai` / `coderabbitai[bot]`. Done when its summary comment exists (body contains `summarize by coderabbit.ai`) and does not contain `review in progress`: the comment is edited in place, so the first marker stays through every later review.
- **Cursor Bugbot** — `cursor[bot]`. In-progress = it posted a "reviewing" comment / pending check and no finished summary yet; done = its review comment/summary is posted (or its check run concluded). Poll the issue/review comments every 30s (max ~10).
- **A repo's own reviewer bot**: any other `[bot]` login that leaves reviews. Some read only replies addressed to them; see SKILL.md Step 8D.

## Reply to a thread (keep open)
```bash
gh api graphql -F t="$THREAD_ID" -F body="$BODY" -f query='
mutation($t:ID!,$body:String!){ addPullRequestReviewThreadReply(
  input:{pullRequestReviewThreadId:$t, body:$body}){ comment{ id } } }'
```
For a **general** (non-thread) comment, reply with another issue comment: `gh pr comment "$PR" --body "$BODY"`.

## Resolve a thread
```bash
gh api graphql -F t="$THREAD_ID" -f query='
mutation($t:ID!){ resolveReviewThread(input:{threadId:$t}){ thread{ isResolved } } }'
```
(Never resolve a `❓ Clarify` thread — leave it open for the reviewer.)
(Never resolve a CodeRabbit thread either, and don't `@coderabbitai` inside it — see SKILL.md 8B. Once all its findings are handled, post one general comment:)
```bash
gh pr comment "$PR" --body "@coderabbitai resolve"
```

## Auth / errors
- Not authenticated → `gh auth login`.
- GraphQL needs the repo's `read`/`write` scopes; resolving requires write access to the PR.
