# Claim a review before fixing it

**A 👀 (`eyes`) reaction on a review claims it.** Another actor can be about to fix the same
review: a reviewer bot's own rework agent, or another session. Two fixers on one branch push
over each other, and neither can tell from the branch that the other started. The reaction is
the signal both sides read, so every toolbox skill that fixes a review checks it and sets it.

## The rule

1. **Read the review's 👀 before fixing any of its findings.**
2. **👀 from anyone but you → the review is held.** Fix none of its findings, post no reply on
   it, resolve none of its threads. Report it as `held by <login>` and move on to the next review.
3. **No 👀, or only yours → add yours and go on.** Add it as the identity that will push the fix
   (the one the host CLI is logged in as), right before the first fix, not at triage: a claim
   on a review the user then skips holds it for nothing.
4. **Read it once more after adding yours.** Another 👀 that landed in the same minute is a tie:
   fix nothing on that review, and report both claims for the user to settle.
5. **Leave your 👀 in place after the fix.** It records who took the review.

**On a shared identity, yours is what this session added.** When the host's instructions say the
host CLI runs as the same account as another fixer (two automations on one bot token), that
fixer's 👀 reads as yours. There, a 👀 is yours only if this session added it:

- **A 👀 from your account that this session did not add → held** by the other fixer. Report it as
  `held by <login> (shared identity)`, whatever `mine` reads: an app token's `viewerHasReacted`
  can read false, then true, on the same 👀.
- **Adding yours can return theirs.** `addReaction` on a 👀 that already exists adds nothing and
  returns that one, with its own `createdAt`. Take the time just before the add, then wait one
  second: a `createdAt` earlier than that time, or in the same second, is a 👀 the other fixer
  added after your read: held, fix nothing on it.

A host whose instructions name no such fixer is not shared: rules 2 and 3 apply as written.

## What "the review" is

- **GitHub:** the review object itself, which carries the review body and its inline comments.
  A finding in a thread belongs to the review of the thread's first comment. One 👀 claims every
  finding of that review.
- **GitLab:** there is no review object; the claim sits on the note that carries the finding (the
  first note of its discussion, or the general note). A bot's 👀 on a *trigger* note (the note
  that asked it to review) means it is still reviewing (provider file, "Bot in-progress"), not a
  claim.

## Calls

### GitHub

`REVIEW_ID` is the review's GraphQL node id: `node_id` in the REST review list, or
`pullRequestReview.id` on a thread's first comment (provider file).

```bash
# Who holds it: reactors other than the viewer
gh api graphql -F id="$REVIEW_ID" -f query='
query($id:ID!){ node(id:$id){ ... on PullRequestReview {
  reactionGroups{ content viewerHasReacted
    reactors(first:20){ totalCount nodes{ ... on User{login} ... on Bot{login} } } } } } }' \
  --jq '.data.node.reactionGroups[] | select(.content == "EYES")
        | {others: (.reactors.totalCount - (if .viewerHasReacted then 1 else 0 end)),
           mine: .viewerHasReacted, logins: [.reactors.nodes[].login]}'
# others > 0 → held by the logins that are not yours; others == 0 → unclaimed (the EYES
# group is listed even when nobody reacted).

# Claim it. On a shared identity, take ADD_AT=$(date -u +%FT%TZ); sleep 1 right before the
# call: a createdAt at or before ADD_AT (same second included) is the other fixer's 👀, not
# one this call added. The sleep keeps your own 👀 out of ADD_AT's second.
gh api graphql -F id="$REVIEW_ID" -f query='
mutation($id:ID!){ addReaction(input:{subjectId:$id, content:EYES}){ reaction{ content createdAt } } }'
```

### GitLab

```bash
ME=$(glab api user | jq -r .username)
# Who holds it
glab api "projects/:id/merge_requests/$IID/notes/$NOTE_ID/award_emoji" \
  | jq --arg me "$ME" '[.[] | select(.name == "eyes" and .user.username != $me) | .user.username]'
# Claim it
glab api "projects/:id/merge_requests/$IID/notes/$NOTE_ID/award_emoji" --method POST -f name=eyes
```
