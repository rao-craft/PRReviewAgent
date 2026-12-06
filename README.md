# PRReviewAgent

`prreview` reads a GitHub pull request's whole history, open, draft, closed or merged, named by number or by link, into
one ordered trail of steps: every pushed iteration (with git's range-diff between them), commit, review, thread,
comment, edit, check and event. It finds the decisions in that trail by fixed rules, and cuts the final diff by file.
Each one is quoted from its source with the diff hunks it touched. It only looks.

It is a [Granite](https://github.com/riteshpakala/Granite) agent package. Craft's model calls it in any phase, and the
person can name it (`$prreview`).

## What you can ask

- "Why did #7 read in batches instead of mapping the file?"
- "$prreview what did the first version of https://github.com/harbor/tidebook/pull/7 look like?"
- "Walk me through the thread at https://github.com/harbor/tidebook/pull/7#discussion_r101"
- "Which commit made CI pass?"
- "What changed between the review that asked for changes and the approval?"

A link may carry any tail or fragment GitHub writes: `/files`, `/commits/<sha>`, `#discussion_r…`,
`#issuecomment-…`, `#pullrequestreview-…` or `#diff-…R14`. The answer then says which units the link lands in
(`focus`). A closed pull request reads like a merged one, and a deleted head branch or fork does not matter: GitHub
keeps `refs/pull/<N>/head` in the base repository.

## What you get

A `trail` answer, a page at a time: the pull request, its iterations, the decisions with their kind, basis and outcome,
the gaps (what could not be read, and why), the main steps and the final files. Every other action reads one unit in
full: a `step`, a `decision`, a `file` (with `depth` for the base's history of each replaced range) or an `iteration`.

A walk:

1. `{"url": "https://github.com/harbor/tidebook/pull/7#discussion_r101"}`: the trail, with `focus` naming the thread's
   decision, its review step and its hunk.
2. `{"action": "decision", "trail": "<id>", "decision": 3}`: the thread whole, every comment quoted, the hunk it was
   anchored on and the push that touched it.
3. `{"action": "step", "trail": "<id>", "step": 16}`: the force push, with range-diff's pairs.
4. `{"action": "file", "trail": "<id>", "path": "src/reader.swift", "depth": 2}`: the final hunks, the steps that
   shaped each, and the base commits that wrote the lines they replaced.
5. `{"action": "iteration", "trail": "<id>", "iteration": 3}`: its commits and every step of it, minor ones included.

Follow-ups read the kept trail and call nothing.

## A private repository

prreview never signs in. Every GitHub read goes through GitAgent's `history`, which prreview needs (`git`). `history`
reads through gh's login, then a GH_TOKEN the host keeps for git, then anonymously. When none can see the pull request,
git answers with a sign-in, and prreview refuses `reach`, naming the reason word:

- `signed-out`: git started gh's web sign-in. The person opens its page and enters its code, which Craft shows on the
  call's card.
- `private-or-missing`: git asks the person for GH_TOKEN, a token of an account that can see the repository, entered on
  git's ask on the call's card, never in the conversation.
- `token-refused`: git asks for a new GH_TOKEN the same way.

Each refusal ends with the call's own input, so the same call can be made again once the person has signed in.

## What it never does

- It runs no `gh`, no `curl` and no git transport. Its own git reads the store `history` fetched, with
  `-c protocol.allow=never`.
- It writes nothing in the project's folder and changes no checkout. It keeps everything under the support folder the
  host gives it.
- It declares no secret, and is handed none.
- It gives no reasons of its own: every string is a quote, an id, a name, a path, a sha, a time or a declared word.

## More

- [`Docs/Reference.md`](Docs/Reference.md): every field, action, rule and refusal.
- [`TESTING.md`](TESTING.md): the suite, the fixture and what has never run live.
- [`Schema/`](Schema): what it takes and answers, as JSON Schema.

MIT licence.
