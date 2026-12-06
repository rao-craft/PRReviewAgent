# prreview reference

`prreview` reads a GitHub pull request's whole history into one ordered trail of steps, the decisions fixed rules find
in it, and its final diff by file. Every string it answers is a quote of its source, an id, a name, a path, a sha, a
time or a declared word. Craft's model says what it means.

## 1. How an app finds it

- **The record.** `PRReviewRecord.swift` puts the package in Granite's roster section (`__DATA_CONST,__granite`). An
  app that links `PRReviewAgent` finds `prreview` with nothing listed by hand.
- **Installed.** `craft agents add <folder>` builds the runner as Granite's `AgentInstaller` does. `prreview` needs
  `git` (GitAgent) installed beside it.
- **In ask mode.** `{}` reads the open pull request of the folder's branch. `{"url":"https://github.com/o/r/pull/7"}`
  reads that one, whatever the folder is. `{"repository":"o/r","number":7}` does the same without a link.

## 2. Where it is available, what it needs, what it keeps

| Value | What it says |
| --- | --- |
| `word` | `prreview` |
| `phases` | `sourcing`, `strategizing`, `craft`, `test`: every action looks, so it is available in all four |
| `requires` | the internet: `history` reads GitHub |
| `needs` | `git`: `history` into prreview's support folder; `status` and `list` for the folder's branch; `runs` for a failed run's log |
| `keeps` | each trail by its head, and the records and store git reads for it, on this Mac only |
| `lanes` | 1: two calls would race on one repository's store and one pull request's records |
| `guide` | empty: the declared actions and field notes say how to call it |
| `secrets` | none: GitAgent holds GH_TOKEN, and prreview is handed nothing to read GitHub with |

The support folder Craft keeps for it is `~/.rao/apps/craft/agent-support/PRReviewAgent/`:

```
github/<owner>/<name>.git                        the store: GitAgent's bare repository; prreview only reads it
github/<owner>/<name>/pull/<n>/records/*.json    GitHub's records as `history` last wrote them
trails/index.json                                prreview-index/1
trails/<owner>/<name>/<n>/<head>.<digest>.json   prreview-trail/1, one per build whose digest is new
trails/<owner>/<name>/<n>/git-<key>.json         prreview-git/1: the git layer, kept by its key
scratch/                                         emptied at the start of each build
```

## 3. What a call takes

| Field | What it is |
| --- | --- |
| `action` | `trail`, `step`, `decision`, `file` or `iteration`; left out, `trail` |
| `url` | the pull request's link, with any tail or fragment, or `owner/name#7` |
| `number` | the pull request's number; with no `url` and no `repository`, git resolves it against the folder's remote |
| `repository` | `owner/name`, with `number` |
| `trail` | a kept trail's id: read it, with nothing fetched |
| `step`, `decision`, `iteration` | a unit's id |
| `path` | a file of the final diff |
| `depth` | for `file`: how many earlier base commits to read for each replaced range (`git log -L`) |
| `page` | the page `more` names |
| `directory` | Craft's: the project folder |

The person's ask is never read: a `#N` in it may name an issue. Each action is handed only the fields it reads.

## 4. Links and states

**Forms.** `https://github.com/<owner>/<name>/pull/<N>` with any tail of path segments, a trailing slash, a query and a
fragment; http or https in any case, or no scheme; `www.` or not; angle brackets as a chat pastes them; and the short
form `owner/name#N`. Another host, GitHub Enterprise included, is `call`; so is a link to GitHub's API, which names
the page to give instead. A link that is not a pull request's, or a bare number, is `input`. `Tests/Fixtures/links.json`
holds every form.

**States.** Every state reads the same way, because `history` fetches `refs/pull/<N>/head`, which GitHub keeps in the
base repository for open, closed and merged pull requests alike. A deleted head branch or fork does not matter, and
`refs/pull/<N>/merge` (GitHub's trial merge, only while open) is never named.

| State | `pull.state` | What the trail ends with |
| --- | --- | --- |
| open | open | no end step; `pull.ended` absent |
| draft | open, `draft` true | no `ready` step |
| closed without merge | closed | the `closed` step; `end` decision, basis `closed`; `ended.how` closed |
| merged with a merge commit | merged | `ended.how` merged |
| merged by squash | merged | `ended.how` squashed |
| merged by rebase | merged | `ended.how` rebased |
| merged, method not told | merged | `ended.how` unknown; gap `merge-unknown` |
| reopened | open | closed and reopened steps |
| head branch or fork deleted | any | a `branch-deleted` step (minor); `pull.branch` keeps the name |

**Not the folder's repository.** A link or `repository` need not name the folder's repository. Nothing in the folder
is read for it, by prreview or by `history`, and nothing is written there.

**`focus`.** A `trail` answer to a link with a tail or fragment says what the link names and the units it lands in,
resolved against the kept trail's anchors, so a kept read resolves it offline:

| Tail / fragment | `names` | Lands in |
| --- | --- | --- |
| none, query only | pull | nothing more |
| `/files`, `/commits`, `/checks` | files, commits, checks | nothing more |
| `/commits/<hex>`, `/files/<hex>..<hex>` | commit | the commit's `step` and `iteration` |
| `#discussion_r<id>` | review-comment | the thread's `decision`, the review `step`, the anchored `hunk`, `path`, `line`, `side` |
| `#issuecomment-<id>` | issue-comment | its `step` |
| `#pullrequestreview-<id>` | review | its `step`, and the `request` decision it opened |
| `#diff-<sha256 or md5 of the path>[R or L<n>]` | file-line | `path`, and the final `hunk` holding the line |
| anything else | other | nothing |

Nothing found is `found: false`, never a refusal.

## 5. What it declares

| action | reads | required | gives | mayGive | default in |
| --- | --- | --- | --- | --- | --- |
| `trail` | url, number, repository, trail, page | – | trail, pull, iterations, decisions, gaps, steps, files | more, focus | sourcing, strategizing, craft, test |
| `step` | url, number, repository, trail, step, page | step | trail, step, gaps | more | – |
| `decision` | url, number, repository, trail, decision, page | decision | trail, decision, gaps | more | – |
| `file` | url, number, repository, trail, path, depth, page | path | trail, file, gaps | more | – |
| `iteration` | url, number, repository, trail, iteration, page | iteration | trail, iteration, gaps | more | – |

The table is the core's `PRReviewAction`, the enum the run switches on; `PRReviewActions` declares it to Granite. The
line a host shows its model:

```
Actions, by `action` (left out, the phase's default): trail (looks; default in sourcing, strategizing, craft, test; gives trail, pull, iterations, decisions, gaps, steps, files, more?, focus?); step(step) (looks; gives trail, step, gaps, more?); decision(decision) (looks; gives trail, decision, gaps, more?); file(path) (looks; gives trail, file, gaps, more?); iteration(iteration) (looks; gives trail, iteration, gaps, more?).
```

## 6. What a call answers

A `granite-answer/1` answer: `paths: []`, `action`, and the keys the action gives. Plural keys are rows; a singular
key is one unit in full. Times are ISO-8601 as GitHub or git gives them, dates `YYYY-MM-DD` (UTC), shas 40 hex in units
and 7 in rows.

**Pages.** Every answer is at most 8,000 characters of canonical JSON (sorted keys, no escaped slashes), about 4k
tokens. A `trail` page carries `trail`, `pull`, `iterations` and `focus`, then fills `decisions`, `gaps`, `steps` and
`files` item by item. A unit page carries the unit's header and `gaps`, then fills its lists. A hunk, quote or `said`
longer than a page is split by lines into numbered parts; nothing is dropped. `more` says `page` of `of`.

The fixture's `trail`, page 1, abridged, for `{"url":"https://github.com/harbor/tidebook/pull/7#discussion_r101"}`:

```json
{"action":"trail",
 "decisions":[{"basis":"fixup","id":1,"kind":"rewrite","outcome":["rewritten"],"step":4}, …,
              {"about":{"line":14,"path":"src/reader.swift","side":"new"},"by":"dev-two","id":3,"kind":"thread","outcome":["replied","touched","approved","outdated","resolved"],"step":9}, …],
 "files":["README.md","src/entries.swift","src/reader.swift"],
 "focus":{"decision":3,"found":true,"hunk":7,"line":14,"link":"#discussion_r101","names":"review-comment","path":"src/reader.swift","side":"new","step":9},
 "gaps":[{"kind":"unserved","said":"fatal: remote error: upload-pack: not our ref 1111111…","steps":[5]}, …,
         {"kind":"unstated","paths":["README.md"]}],
 "iterations":[{"commits":0,"head":"1111111","n":1,"served":false}, …],
 "paths":[],
 "pull":{"branch":"batch-reads","ended":{"how":"squashed", …},"read":{"as":"gh","user":"dev-one","visibility":"public"},"state":"merged", …},
 "steps":[{"id":1,"kind":"opened", …}, …],
 "trail":{"counts":{"decisions":17,"minor":6,"steps":30, …},"id":"harbor/tidebook#7@<b6:7>.<digest6>", …}}
```

**A walk.**

1. `trail` from a link to a comment: the rows, and `focus` naming the thread's decision, its review step and hunk.
2. `{"action":"decision","trail":"<id>","decision":3}`: the thread whole, every comment as evidence, its hunks.
3. The decision's `steps`, each read with `{"action":"step","trail":"<id>","step":16}`.
4. `{"action":"file","trail":"<id>","path":"src/reader.swift","depth":2}`: each final hunk with the steps and
   decisions that shaped it, and the base commits that wrote the lines it replaced.
5. `{"action":"iteration","trail":"<id>","iteration":3}`: its commits, every step (minor ones too), range-diff's pairs.
6. `{"action":"trail","trail":"<id>","page":2}` after `more`.

## 7. The trail

**Iterations.** One per head the pull request had: the first head, then each force push's after. An iteration whose
head GitHub no longer serves is `served: false`, and its commits are counted 0.

**Steps.** Each has a kind, a time, who did it, its iteration and its source (a record, a commit or an event).

- Commits stand at their committed date, and never before a parent; events at GitHub's time.
- A replaced commit comes before the force push that replaced it.
- Ties go by kind (opened, force-push, commit, merge-in, review, comment, then the rest, then merged and closed), then
  by source.
- The minor kinds (`request`, `label`, `assign`, `link`, `reference`, `branch-deleted` and their kin) are counted in
  `trail` and listed only in `iteration` answers.
- Ids are integers in order, 1 to N.

## 8. Decisions

| kind | basis | found when | outcome |
| --- | --- | --- | --- |
| `rewrite` | fixup | a commit's message names an earlier commit of the same iteration as `fixup!`/`squash!`, or it changes only lines that one added | `rewritten` (lines) |
| `rewrite` | blame | a commit removes lines an earlier commit of the same iteration added, and adds lines; fixup wins for the same pair | `rewritten` (lines) |
| `rewrite` | range-diff | a `!` pair at a force push | `rewritten`; its interdiff as a hunk |
| `rewrite` | fold | a `<` pair whose patch reverse-applies on the new head | `folded` |
| `drop` | range-diff | any other `<` pair | `gone`, then `survives` (lines) |
| `revert` | revert-message, revert-patch | a commit says it reverts another, or its patch is another's reversed | `reverted`, `restored` |
| `sync` | rebase | a force push whose merge base moved | `clean` or `changed` |
| `sync` | merge-in | a merge of the base into the head | `clean` or `conflicts`, with the resolution as a hunk |
| `thread` | thread | a review thread | `replied`, `touched`, `approved`, `outdated`, `resolved` or `open`, `dismissed` |
| `request` | changes-requested | a review asking for changes | `pushed` or `no-push`, `approved`, `requested-again`, `dismissed` |
| `checks` | transition, rerun | a red stretch that turns green, or a sha re-run | `passed`, `failing`, `rerun`; the run's log quoted (git's `runs`) |
| `text` | title, body, base | the title, the body or the base branch changed | `changed`, each later revision as a diff; a comment's edits stay on its step |
| `end` | merged, closed | how the pull request ended | `squashed`, `merged`, `rebased`, `unknown` or `closed`; `approved-before-head`; `open` (threads still open) |

**Line tracking.** A thread's anchor is carried forward through each later commit's hunks and each force push's
range-diff; the first step whose hunk meets it is `touched`.

## 9. Mentions and gaps

**Mentions.** Texts (bodies, comments, review bodies, commit messages) are scanned for a final path, a `path:line`, a
commit of the pull request, a symbol a final hunk holds, and a quoted line. A file's `said` lists them.

**Gaps.** What could not be read, and why: `unserved`, `lost`, `rest-patch`, `resolution-time`, `run-unread`,
`not-actions`, `deleted-edit`, `ghost`, `merge-unknown`, `base-rewritten`, `moved`, `differs`, `truncated`,
`unstated`, `unanchored`, `anonymous`. Each names the steps, decisions, paths or records it touches, and quotes what was
said. A unit's own `gaps` are the gaps that name it.

## 10. What it keeps

A build keeps the trail whole (`prreview-trail/1`), every unit as it is served, with the anchors a link resolves
against. Its id is `O/R#N@<head7>.<digest6>`; the digest is sha256 over the canonical JSON with the id blanked. A build
whose digest is already kept writes nothing new and answers the same bytes. The git layer is kept by a key of the
heads and bases it read, so a second build of the same pull request runs no blame, range-diff or patch-id.

Follow-ups call nothing. A call with `trail`, and every action but `trail`, reads the kept trail alone: no `git` agent,
no network. `file` with `depth` runs `git log -L` once on the store and keeps the result beside the trail.

## 11. Through git

Every GitHub read is GitAgent's `history`, called through the host:

```json
{"action":"history","owner":"harbor","name":"tidebook","number":7,"into":"<support>/github"}
```

With a bare number, `owner` and `name` are left out, and git resolves the number against the folder's remote. With
neither a link nor a number, prreview first asks git's `status` and `list` for the folder's branch and its one open pull
request. A red check's run is read with `runs` (`watch: false`). prreview never calls `owners`, `show` or `login`, and
never passes a link or a token: it passes the parts its own `PullLink` read.

`history` signs in itself: gh's login, then a GH_TOKEN the host keeps for git, then anonymously. A private repository
nobody can see is answered with `access.read: false` and a reason word, and prreview refuses `reach`
(section 13). The sign-in itself is git's, shown on the call's card by Craft. GitAgent's reference says what `history`
fetches and writes.

## 12. The git it runs itself

All local, read only, on the store `history` fetched, through one door (`GitReader`):

- `-c protocol.allow=never` refuses every transport, and `GIT_NO_LAZY_FETCH=1` keeps a missing object from being
  fetched;
- no global or system config, no attributes file, C locale, UTC, myers with renames and the indent heuristic;
- each read ends after 120 seconds, refused as `reach` naming the command and the step.

A build, in order: `git version` (2.39 or later); which pull request; `history`; the manifest held to its rules; the
records; which shas the store serves; the base point and the iterations; the git layer (G1–G9: merge bases, commit
logs, change hunks, range-diff, folds, patch-ids, blame of removed ranges, the final diff, remerge-diff); the trail;
the trail and index kept; page 1.

## 13. How it refuses

| Kind | When |
| --- | --- |
| `device` | git missing, or below 2.39 |
| `reach` | `signed-out`: git started gh's web sign-in; the person opens its page and enters its code |
| `reach` | `private-or-missing`: GitHub answered 404 to every reader; git asks for GH_TOKEN on the call's card |
| `reach` | `token-refused`: the kept GH_TOKEN was refused (401); git asks for a new one |
| `reach`, `device`, `call` | git refused `history` (SAML, the rate limit, GitHub out of reach, no such pull request), in git's words |
| `reach` | a git read that never answered |
| `call` | which pull request or repository cannot be told; GitLab; another host's link; fields that disagree; nothing kept; an unknown unit or page |
| `input` | a link that is not a pull request's |
| `host` | no support folder; no `git` agent |

Each sign-in refusal says the reason word in backticks and ends with the call's own input as canonical JSON, so the same
call can be made again. A manifest that breaks its rules, a missing or unreadable record, or git answering something
unreadable is a fault, said as it is.

## 14. Lifting PRReviewCore

`PRReviewCore` has no Granite. `PRReviewRun(runner:reading:limits:note:)` takes any `CommandRunning` and any
`RepositoryReading`: a reader whose `history` writes the records and store in `history`'s layout will do.

```swift
let run = PRReviewRun(reading: MyReader())
let facts = try await run.run(PRReviewRequest(url: "https://github.com/harbor/tidebook/pull/7", support: folder))
```

## 15. Testing it

See [`TESTING.md`](../TESTING.md).
