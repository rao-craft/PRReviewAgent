# Testing PRReviewAgent

How `prreview` is tested: its own suite on a made-up pull request, built for real as a git repository on every run and
read through stand-ins for GitAgent's `history`, `status`, `list` and `runs`; a gated build that installs the runner
and calls it over the wire; and a gated live read that has not been run. Nothing in the suite reaches the internet or
signs in.

## The suite

```
taskpolicy -b swift test                                               # the core and the agent
PRREVIEW_BUILD=1 taskpolicy -b swift test --filter PRReviewBuildTests  # the runner installed and called over the wire (gated, minutes)
PRREVIEW_LIVE=1 PRREVIEW_GIT_RUNNER=/abs/GitAgent-runner PRREVIEW_LIVE_PR=https://github.com/<o>/<r>/pull/<n> \
  taskpolicy -b swift test --filter PRReviewLiveTests                  # one public merged pull request, read for real (gated)
PRREVIEW_UPDATE_GOLDEN=1 taskpolicy -b swift test --filter SchemaGoldenTests   # writes Schema/*.schema.json again
```

107 tests: 84 in `PRReviewCoreTests` and 23 in `PRReviewAgentTests`, two of them gated (`PRReviewBuildTests`,
`PRReviewLiveTests`).

Granite is pinned by revision in `Package.swift` and `Package.resolved` at 37777b7 (declared actions, `needs`, the
siblings' pin). The spec this package was built from named 24302eb; 37777b7 is the revision the sibling agents pin and
the one this suite runs against.

A build of the fixture runs about 90 git commands and takes about 15 seconds at background priority, so the suites
share one build per recorded variant (`Built`), and a suite that needs a fresh folder builds its own.

## What it pins

- **Links** (`PullLinkTests`): every row of `Tests/Fixtures/links.json`, the forms accepted with their parts, tail and
  fragment, and the forms refused with their kind; a link to GitHub's API names the page to give instead.
- **Focus** (`FocusTests`): `#discussion_r101` lands on T1's decision, its review step and its anchored hunk, and a
  reply on its root's thread; `#issuecomment-202` and `#pullrequestreview-303` on their steps, and the review that asked
  for changes on its request; `#diff-<sha256>R14` on the final hunk holding line 14, the md5 form on the same file, a
  line outside every hunk `found: false` with its path; `/commits/<a1>` on a1's step in iteration 2, a base commit not
  found; a build by a fragment link and a kept read give the same `focus`, and the kept read runs nothing.
- **States** (`StatesTests`): a closed, unmerged pull request read by a link with a tail and a fragment, its head
  branch deleted, ends with its `closed` step and an `end` decision of basis `closed`, its final diff its last head's;
  merged by squash, merge commit, rebase and a method not told (gap `merge-unknown`); open and draft with no end;
  reopened; a deleted fork or base branch misses nothing. No command names `refs/pull/`.
- **The trail, exactly** (`TrailBuildTests`): the three iterations (the first unserved and lost), the 30 steps in
  order, the 17 decisions with kind, basis and outcome, the files in bytewise order with the steps that shaped each
  hunk, the gaps, the pull request's row and how it was read, the threads carried, and the calls made of git.
- **The rules** (`FoldTests`, `RewriteTests`, `RevertTests`, `SyncTests`, `ThreadTrackTests`, `ChecksTests`,
  `StepOrderTests`, `MentionsTests`, `EditsTests`): a3 folded, a1 gone with nothing surviving; a3 a fixup of a2, b6 a
  blame rewrite of b2, b4 a revert and never a drop; the rebase at the force push `changed` and mi's conflict resolved
  in README; T1 touched at the force push, T2 by b6, T3 open; the red stretch passing at mi with run 9002 quoted, b6 a
  rerun; commits at their dates, parents first, replaced commits before their push, ties by kind, minor kinds only
  counted; paths, quotes, commits and symbols mentioned, README unstated; the body's revisions one `text` decision of
  two `git diff --no-index` diffs made over scratch files, never in the store.
- **Variants** (`VariantsTests`, `AnonymousTests`): a status from another service is `not-actions` and its stretch
  `failing`; a deleted edit and a ghost author name their step; a commit list cut short and a head that moved are
  said. Read anonymously, events come from the REST timeline, reviews and comments from their REST records, there is
  no viewer and no body revision, the force pushes have no replaced head, threads are outdated by `position` with no
  resolution, and one `anonymous` gap names the four unread records.
- **Records** (`RecordsTests`, `TimelineRecordTests`): each record reader on its file; a record outside
  `support/github`, a listed record missing or not JSON, another format, another number or another repository is a
  fault; the GraphQL fragment list is `graphql-fragments.txt`, every REST event has its GraphQL twin's kind, an unknown
  type is `other` keeping its name.
- **Git's own outputs** (`RangeDiffTests`, `BlameTests`, `DiffParseTests`, `ProcessTests`): every range-diff mark and
  an interdiff, and the fixture's a→b pairs; blame's porcelain grouped, the boundary skipped; renames, binaries, new and
  deleted files, `-U0`, and mi's remerge-diff; a command past its limit, a missing tool, standard input closed.
- **Pages** (`PagesTests`): every page of every action over the fixture is at most 8,000 characters with `focus`; the
  pages join to the whole; a 50-file trail fits page 1, a 400-file trail pages with nothing twice or missing; a hunk and
  a `said` longer than a page are split into numbered parts that join back.
- **Evidence only** (`EvidenceOnlyTests`): every string of every answer of every action over the fixture (a `trail` by a
  link with a fragment, every step, decision and iteration, every file with `depth`) is a piece of a record, of the
  manifest, of the fixture's shas, of what git printed or the command it ran, or of the call's link; or an id, a sha, a
  time, a date, a commit's page by its sha, or a declared word; or such pieces joined (a check's name and conclusion, a
  push's two shas).
- **Keeping** (`KeepTests`, `DeterminismTests`): the trail, index, anchors and git layer kept at their paths;
  follow-ups by id, link, number and `repository` run no command and call nothing; a number kept for two repositories
  asks for `repository`; a file's base history made once and read from beside the trail after; two fresh folders give
  byte-identical pages and one id; a second build in one folder calls `history` once and runs no blame, range-diff or
  patch-id; a new comment gives a new id, and the old id still reads.
- **Refusals** (`RefusalTests`): the three sign-in reasons, each `reach` with its reason word, the page and code or the
  token git asks for, and the call's own input to make again; once signed in, the same call builds; each recorded
  `history` refusal keeps GitAgent's kind and words; an unread run is a gap; the folder's repository and branch; links
  and fields the caller corrects; nothing kept and unknown units; no support folder; a git read that hangs ended at a
  1-second limit, naming the command and the store.
- **Only looks** (`LooksTests`, `NoGitHubTests`): the host's checkout is the same after every action; the store is as
  `history` left it; `support/github` is unchanged by prreview, which writes only `trails` and `scratch`. Every command
  is git with `-c protocol.allow=never` and `GIT_NO_LAZY_FETCH=1`, none fetches or writes a ref, no environment carries
  a token, and the sources name no GitHub tool or token as code (the one `api.github.com` literal refuses API links).
- **The agent** (`PRReviewAgentTests`, `PRReviewActionsTests`, `NeedsTests`, `SignInTests`, `SchemaGoldenTests`): the
  record is found; the static values; no secret, and a host's secrets are not handed on; the summary names no rule.
  Granite's `AgentActionCheck` finds nothing; the declaration is the core's table; the line a host shows, word for
  word; every action's answer in every phase passes `AgentAnswerCheck` through `AnyAgentPackage.perform` and fits a
  page; a broken answer is refused. A link calls `history` then `runs` and never `status`, a bare number leaves the
  repository to git, neither reads the folder's branch first, follow-ups call nothing and need no `git` installed, no
  `git` is `host`. Each sign-in reason is a `reach` refusal with the same call again, the same call builds once signed
  in, prreview adds no interaction, and its ask of git carries no link and no token. The schema files are what the
  package says.

## The fixture

`FixtureRepo` builds a real repository on each run, with explicit dates, made-up people (dev-one, dev-two, dev-three)
and a made-up project (`harbor/tidebook`): `origin.git`, a bare repository with `uploadpack.allowAnySHA1InWant` on, so a
force-pushed commit no ref holds can still be fetched by its sha, as GitHub serves one; and `work/tidebook`, a
checkout the tests hold unchanged.

The story, pull request #7, "Read tides with mmap", then "Read tides in batches":

- main has m1–m3 (2026-02-20 to 02-22). dev-one opens a draft on 2026-03-01 at 10:20 with a head GitHub no longer
  serves (`1111…`), then force-pushes a1 (map the file), a2 (count entries) and a3 (a fixup of a2).
- A review is requested of dev-two, the pull request is marked ready and labelled `performance`. dev-two asks for
  changes at a3 with thread T1 on a1's map line (`src/reader.swift`:14); dev-one replies.
- main moves to m4. dev-one force-pushes b1–b5 rebased on it: b2 is a2 changed, b3 is reverted by b4, a3 is folded
  into b2, a1 is gone. The title is renamed. dev-three comments (edited once) and, once asked, reviews with T2 on b2's
  count line and T3 on a line of b1.
- main moves to m5 (a README change). dev-one merges main in as mi (the README conflict resolved by hand), dev-two
  approves at mi, and b6 rewrites b2's count line. #9 is connected and cross-referenced; the body has three revisions,
  the last naming `src/entries.swift`.
- dev-two merges it on 2026-03-03 as the squash s1, and the head branch is deleted. Checks fail at a3 and b5 (run
  9002), pass at mi, and fail then pass at b6.

`make_fixtures.py` (kept beside the spec this was built from, not in this repository) wrote the recordings; each
token `@a1@` (and `@a1:7@`) is substituted with the fixture's sha when a test reads it. The base tip fetched is s1.

## The stand-ins

- **The fake `history`** (`FakeHistory`) plays GitAgent's `history` from a recorded variant: it builds
  `<into>/harbor/tidebook.git` as GitAgent would (`git init --bare`, `gc.auto 0`, each `fetched` sha fetched by id from
  `origin.git` under `refs/history/7/…`, each `unfetched` one never), writes the variant's records (falling back to
  `base/`) with tokens substituted, and answers its `answer.json`. A variant with a `.refusal.json` is GitAgent's
  refusal instead. It is the test's, never prreview's code.
- **The git agent.** `StandInReading` (core suites, through `RepositoryReading`) and `StandInGit` (agent suites, an
  `AgentHostAgents` serving `git`) answer `history` from the fake, and `status`, `list` and `runs` from
  `Tests/Fixtures/git/`. Each keeps every call, so a test reads what prreview asked of git, and in what order.
- **The tripwire.** `Tests/Fixtures/tripwire/bin/gh` and `curl` log that they were run and fail. Every test runs
  prreview with `PATH=<tripwire>/bin:/usr/bin:/bin` (the agent suites set it for the test process, since
  `AnyAgentPackage` runs with the process's environment), and every tearDown holds the log empty: prreview never ran gh
  or curl.

## What has never run live

- `userContentEdits.diff` read as each revision's whole text;
- GitHub serving a force-pushed commit by sha;
- GitHub's order of commits against their dates;
- the REST walk of unserved commits;
- an anonymous read end to end: the REST timeline's force-push fields, and `position` null as outdated;
- GitAgent's `history` itself against these recordings: it is built (GitAgent 6138e90), its manifest and record
  layout match what prreview decodes, and its query asks for the same 27 event fragments as `graphql-fragments.txt`,
  but the recordings were written from the spec, not captured from it;
- a nested `git` `history` call in Craft's ask mode, with its sign-in on prreview's card (Craft c3a3ad0f);
- a private repository through gh's web sign-in, and through a kept GH_TOKEN;
- a SAML refusal;
- a first fetch of a large repository.

## Runs on this Mac

- 2026-12-06: `taskpolicy -b swift test`: 107 tests (84 PRReviewCoreTests, 23 PRReviewAgentTests), 0 failures,
  2 skipped (the gated build and live tests), 278 s at background priority.
- 2026-12-06: `PRREVIEW_BUILD=1 taskpolicy -b swift test --filter PRReviewBuildTests`: 1 test, 0 failures, 195 s. The
  installed runner describes five actions and reads a pull request by its link over the wire.
