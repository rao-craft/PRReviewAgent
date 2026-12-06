# craft-agent/1 · prreview

Reads a GitHub pull request's whole history, open, draft, closed or merged, named by number or by link (every pushed iteration, commit, review, thread, comment, edit, check and event), into one ordered trail of steps, the decisions found in it by fixed rules, and its final diff by file, each quoted from its source with the diff hunks it touched.

prreview's copy of Craft's agent standard (`craft-agent/1`, Craft's `Schema/Agent.md`), written by
`craft agents schema prreview` from its record. Everything above **Changes** is written again each time; Changes is
prreview's own log.

| File | What it holds |
| --- | --- |
| [`prreview.input.schema.json`](prreview.input.schema.json) | What it takes, as JSON Schema |
| [`prreview.answer.schema.json`](prreview.answer.schema.json) | What it answers: `granite-answer/1` with its own kinds |

## What it takes

| Field | Required | What it is |
| --- | --- | --- |
| `action` | no | what to read; left out, the phase's default |
| `url` | no | the pull request's link on github.com (`https://github.com/owner/name/pull/7`, with any tail such as `/files` or `#discussion_r…`), or `owner/name#7`; it is read whatever the folder is, and a tail or fragment that names a commit, a file line, a review or a comment is answered as `focus` |
| `number` | no | the pull request's number; left out with no `url`, the open pull request of the folder's branch |
| `repository` | no | `owner/name` on GitHub, with `number`; left out, the folder's remote |
| `trail` | no | `trail.id` from an earlier answer: read from that kept trail, with nothing fetched |
| `step` | no | a step's id in the trail |
| `decision` | no | a decision's id in the trail |
| `iteration` | no | an iteration's number in the trail |
| `path` | no | a file of the final diff, as `files` lists it |
| `depth` | no | for `file`: how many earlier commits of the base to read for each replaced range (`git log -L`); left out, none |
| `page` | no | the page `more` names |

`directory` is filled by Craft with the project folder. The person's request and the host's model are offered
beside the call, never in it.

## What it keeps

Each pull request's trail by its head commit, and the GitHub records and copy of each repository's history git reads for it, on this Mac only (`keeps`): in the folder Craft keeps for it,
`~/.rao/apps/craft/agent-support/PRReviewAgent/`, handed over as `host.support` and kept across calls, updates, rebuilds
and removal.

## What it needs

The agents it calls itself (`needs`), through Craft, each as that agent's own call under this one:

| Agent | Why | Where it can be had |
| --- | --- | --- |
| `git` | reads the pull request's GitHub records and pushed commits into prreview's support folder (`history`), signed in through gh, a GH_TOKEN kept for git, or anonymously; says which repository the folder is and a branch's open pull request; reads a failed run's jobs and log | <https://github.com/rao-craft/GitAgent> |

A call of it is allowed with this agent's; Craft refuses a need that is not installed, with the install named.

## Where it is available

Craft's model may call it on its own choice in: `sourcing`, `strategizing`, `craft`, `test` (`phases`). The person's `$prreview`
runs it in a question whatever it lists. Each call is handed the phase it was made in (`host.phase`), and does
what matters there.
A call made in `sourcing` or `strategizing` changes nothing: no file in the project's folder, nothing outside this Mac.

It requires the internet (`internet`) (`requires`): while that does not hold, Craft leaves it out of the turn
and tells a call to it why.

## What it makes

Nothing declared yet (`makes`): Craft holds no file for it and measures no `made`.

## What it answers

A `granite-answer/1` answer (Granite's `Schema/GraniteAgent.md` §4.2): `paths`, `made` against `expected` by kind and
name, `problems` for what it could only do in part, `payloads` for files that keep a standard of their own,
`interactions` for what it asks a client to do with its files (`preview`: Canvas, in Craft), and its own keys beside
them. Craft measures each call by what it made of what it expected.

prreview's own keys are the action that ran and the keys that action gives (`Docs/Reference.md`): `trail`, `pull`,
`iterations`, `decisions`, `gaps`, `steps` and `files` for `trail`, with `more` past one page and `focus` for a link
with a tail; `trail`, the unit and its `gaps` for `step`, `decision`, `file` and `iteration`. `paths` is always `[]`.

## How it refuses

With an `AgentRefusal`: a kind and reasons, each with its fix. `input` and `call` are the call's to correct; `build`,
`device`, `reach`, `model` and `host` what stood in the way; `answer` and `parse` its own bug.

## Changes

Each change made to make this agent more precise, dated, with the regime run that measured it and what it
made of what it was asked before and after (`TESTING.md`). Newest first.
