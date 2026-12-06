//  WHAT: Thread decisions: each review thread (signed in, `threads.json` joined to its root comment; anonymously, each
//        comment with no `in_reply_to_id`), opened at the review step that holds its root, with its replies, the first
//        later step whose hunk meets its anchor as the anchor is carried forward, GitHub's outdated flag, who resolved
//        it or that it is still open, and a later approval by its author. The anchor carried to the head gives the
//        final hunks it lies in.

import Foundation

extension TrailWork {
    func threadDecisions() {
        let comments = gathered.reviewComments
        let roots: [(ReviewCommentsRecord.Item, ThreadsRecord.Thread?)]
        if let threads = gathered.threads {
            roots = threads.compactMap { thread in
                guard let root = thread.root, let comment = comments.first(where: { $0.id == root }) else { return nil }
                return (comment, thread)
            }
        } else {
            roots = comments.filter { $0.replyTo == nil }.map { ($0, nil) }
        }
        for (root, thread) in roots {
            guard let opened = root.reviewId.flatMap(step(ofReview:)) ?? stepAt(root.createdAt) else { continue }
            var decision = DecisionDraft(kind: .thread, basis: .thread, by: root.user?.login, step: opened)
            decision.thread = root.id
            decision.url = root.htmlUrl
            let side: Side = (root.side ?? thread?.diffSide ?? "RIGHT").uppercased() == "LEFT" ? .old : .new
            let line = root.originalStartLine ?? root.originalLine ?? root.line ?? 1
            let end = root.originalLine.flatMap { $0 != line ? $0 : nil }
            let current = root.commitId.flatMap { $0 != root.originalCommitId ? String($0.prefix(7)) : nil }
            decision.about = PRAbout(path: root.path ?? "", line: line, end: end, side: side, commit: root.originalCommitId.map { String($0.prefix(7)) },
                                     current: current)
            var timed: [PROutcome] = []
            var evidence: [EvidenceDraft] = []
            let replies = comments.filter { $0.replyTo == root.id }.sorted { Dates.instant($0.createdAt) < Dates.instant($1.createdAt) }
            for comment in [root] + replies {
                let at = comment.reviewId.flatMap(step(ofReview:)) ?? stepAt(comment.createdAt)
                evidence.append(EvidenceDraft(step: at, by: comment.user?.login, at: comment.createdAt,
                                              source: PRSource(kind: .threadComment, ref: String(comment.id), url: comment.htmlUrl),
                                              quote: comment.body ?? ""))
                if let node = comment.nodeId, let edits = gathered.edits?.byNode[node]?.nodes, edits.count > 1 {
                    for edit in edits.sorted(by: { Dates.instant($0.editedAt ?? $0.createdAt) < Dates.instant($1.editedAt ?? $1.createdAt) }).dropLast() {
                        evidence.append(EvidenceDraft(step: at, by: edit.editor?.login, at: edit.editedAt ?? edit.createdAt,
                                                      source: PRSource(kind: .edit, ref: edit.id ?? node, url: comment.htmlUrl), quote: edit.diff ?? ""))
                    }
                }
                if comment.id != root.id { timed.append(PROutcome(fact: .replied, step: at, by: comment.user?.login)) }
            }
            if let anchored = commentHunks[root.id] { decision.hunks.append(book.hunk(anchored, role: .anchored)) }

            // Carried forward: touched, and where it lands at the head.
            var landed: (path: String, line: Int, end: Int)?
            if side == .new, let commit = root.originalCommitId {
                let (touch, at) = carry(path: root.path ?? "", line: line, end: end ?? line, from: commit)
                if let touch {
                    timed.append(PROutcome(fact: .touched, step: touch.step, hunk: touch.hunk))
                    decision.hunks.append(book.hunk(touch.hunk, role: .touched))
                    touched.append((touch.step, decisions.count))
                }
                landed = at
            } else if side == .old {
                landed = (root.path ?? "", line, end ?? line)
            }
            if let landed { decision.anchored = finalHunks(path: landed.path, line: landed.line, end: landed.end, side: side) }

            if let by = root.user?.login,
               let approval = gathered.reviews.first(where: { $0.by == by && $0.state == .approved && (step(ofReview: $0.id) ?? 0) > opened }),
               let at = step(ofReview: approval.id) {
                timed.append(PROutcome(fact: .approved, step: at, by: by, commit: approval.commit.map { String($0.prefix(7)) }))
            }
            if let review = root.reviewId,
               let dismissal = steps.firstIndex(where: { $0.kind == .dismissed && dismissedReview($0) == review }) {
                timed.append(PROutcome(fact: .dismissed, step: dismissal + 1))
            }
            decision.outcome = timed.sorted { ($0.step ?? 0) < ($1.step ?? 0) }
            let outdated = thread?.isOutdated ?? (gathered.threads == nil ? root.position == nil : false)
            if outdated { decision.outcome.append(PROutcome(fact: .outdated)) }
            if let thread {
                if thread.isResolved == true {
                    decision.outcome.append(PROutcome(fact: .resolved, by: thread.resolvedBy?.login))
                    resolvedThreads.append(decisions.count)
                } else {
                    decision.outcome.append(PROutcome(fact: .open))
                }
            } else {
                anonymousThreads.append(decisions.count)
            }
            decision.evidence = evidence
            decision.steps = Array(Set([opened] + decision.outcome.compactMap(\.step))).sorted()
            decisions.append(decision)
        }
    }

    /// The step at or just before `iso`.
    func stepAt(_ iso: String?) -> Int? {
        guard let iso else { return nil }
        let date = Dates.instant(iso)
        return steps.lastIndex { $0.date <= date }.map { $0 + 1 }
    }

    func dismissedReview(_ draft: StepDraft) -> Int? {
        gathered.events.first { $0.id == draft.source.ref }?.dismissedReview
    }

    /// The anchor `[line, end]` of `path` at `commit`, carried through every later change: the iteration's later
    /// commits, a merge-in's first-parent diff, and each later force push's rewrite diff.
    func carry(path start: String, line: Int, end: Int, from commit: String) -> (touch: (step: Int, hunk: Int)?, at: (path: String, line: Int, end: Int)?) {
        guard let iteration = layer.iteration(of: commit) else { return (nil, nil) }
        var chain: [(step: Int, files: [GitFile])] = []
        let own = layer.iterations[iteration - 1].commits
        let list = own.contains(commit) ? own : (iteration >= 2 ? layer.afters[iteration - 2].commits : [])
        if let at = list.firstIndex(of: commit) {
            for sha in list[(at + 1)...] { if let id = step(ofCommit: sha) { chain.append((id, gathered.change(sha))) } }
        }
        var complete = true
        for push in iteration..<(layer.iterations.count) where push - 1 < layer.pushes.count {
            guard let id = step(ofPush: push), let rewrite = layer.pushes[push - 1].rewrite else { complete = false; break }
            chain.append((id, rewrite))
            let kept = Set(layer.afters[push - 1].commits)
            for sha in layer.iterations[push].commits where !kept.contains(sha) {
                if let id = step(ofCommit: sha) { chain.append((id, gathered.change(sha))) }
            }
        }
        var path = start, low = line, high = end
        var touch: (step: Int, hunk: Int)?
        for (id, files) in chain {
            guard let file = files.first(where: { $0.oldPath == path }) else { continue }
            if file.status == .deleted { return (touch, nil) }
            let carried = LineTrack.carry(line: low, end: high, through: file.hunks)
            if touch == nil, let index = carried.touched {
                let hunk = file.hunks[index]
                touch = (id, book.id(draft(id).hunkKind, step: id, path: file.path, text: HunkBook.text(hunk)))
            }
            path = file.path
            low = carried.line
            high = carried.end
        }
        return (touch, complete ? (path, low, high) : nil)
    }

    /// The final hunks of `path` whose range on `side` meets `[line, end]`.
    func finalHunks(path: String, line: Int, end: Int, side: Side) -> [Int] {
        guard let final = layer.final, let index = final.files.firstIndex(where: { $0.path == path }), index < finalHunks.count else { return [] }
        var out: [Int] = []
        for (h, hunk) in final.files[index].hunks.enumerated() {
            let start = side == .new ? hunk.newStart : hunk.oldStart
            let count = side == .new ? hunk.newCount : hunk.oldCount
            let range = count == 0 ? start...start : start...(start + count - 1)
            if range.overlaps(line...max(line, end)) { out.append(finalHunks[index][h]) }
        }
        return out
    }
}
