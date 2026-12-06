//  WHAT: The steps: opened, each commit once in the first iteration that holds it (a merge of the base is merge-in),
//        each timeline event, each review and issue comment, and each body revision after the first; ordered by (time,
//        kind order, source), then moved so no commit comes before its parent and no replaced commit after the force
//        push that replaced it, with opened first.

import Foundation

extension TrailWork {
    func makeSteps() async throws {
        var drafts: [StepDraft] = []
        let g = gathered
        let pull = g.pull

        // opened, and the body's revisions.
        let revisions = bodyRevisions()
        var opened = StepDraft(kind: .opened, at: g.header?.createdAt ?? pull.createdAt ?? "",
                               source: PRSource(kind: .body, ref: g.header?.id ?? "pull-\(g.number)", url: pullURL))
        opened.by = pull.user?.login ?? g.header?.author?.login
        opened.ghost = opened.by == nil
        opened.said = revisions.first?.text ?? pull.body ?? ""
        opened.closes = closingIssues().map { issue in
            PRClosed(number: issue.number, title: issue.title ?? "", state: (issue.state ?? "open").lowercased(),
                     repository: otherRepository(issue.repository?.nameWithOwner), said: TextDiff.lf(issue.body ?? ""), url: issue.url)
        }
        drafts.append(opened)
        if g.signedIn {
            for (index, revision) in revisions.enumerated().dropFirst() {
                var body = StepDraft(kind: .body, at: revision.at, source: PRSource(kind: .edit, ref: revision.id, url: pullURL))
                body.by = revision.by
                body.said = revision.text
                body.revision = index
                let diff = revision.deleted ? "" : try await texts.diff(revisions[index - 1].text, revision.text)
                body.edits = [PREdit(at: revision.at, by: revision.by, deleted: revision.deleted ? true : nil, diff: diff)]
                drafts.append(body)
            }
        }

        // Commits, from git and the REST walk.
        let pr = Set(prCommits)
        for sha in prCommits {
            guard let commit = g.commit(sha) else { continue }
            let mergeIn = commit.isMerge && !pr.contains(commit.parents[1])
            var draft = StepDraft(kind: mergeIn ? .mergeIn : .commit, at: commit.committed,
                                  source: PRSource(kind: .commit, ref: sha, url: commitURL(sha)))
            draft.basis = .committed
            draft.by = g.logins[sha]
            draft.author = commit.author
            draft.iteration = layer.iteration(of: sha) ?? g.rest.first { $0.commit.sha == sha }?.iteration ?? 1
            draft.said = commit.message
            draft.commit = sha
            draft.parents = commit.parents
            draft.checks = checks(of: sha)
            draft.files = g.change(sha)
            draft.hunkKind = g.rest.contains { $0.commit.sha == sha } ? .rest : .change
            drafts.append(draft)
        }

        // Events.
        for item in g.events {
            guard let kind = item.kind else { continue }
            var draft = StepDraft(kind: kind, at: item.at ?? "", source: PRSource(kind: .event, ref: item.id))
            draft.by = item.actor
            draft.type = kind == .other ? item.type : nil
            switch kind {
            case .forcePush:
                let index = g.pushes.first { $0.item.id == item.id }?.index
                draft.push = index
                if let index, index - 1 < layer.pushes.count { draft.files = layer.pushes[index - 1].rewrite ?? [] }
                draft.commit = item.after
            case .title, .base:
                draft.said = item.current
                draft.was = item.previous
            case .label, .unlabel: draft.said = item.label
            case .request, .unrequest: draft.said = item.requested
            case .assign, .unassign: draft.said = item.assignee
            case .milestone, .demilestone: draft.said = item.milestone
            case .reference, .link, .unlink:
                draft.said = item.named.flatMap { named in named.number.map { "#\($0)" } }
                draft.source.url = item.named?.url
            case .dismissed: draft.said = item.dismissal
            case .commitReference, .merged: draft.commit = item.commit
            default: break
            }
            drafts.append(draft)
        }

        // Reviews and issue comments.
        for review in g.reviews {
            guard let state = review.state else { continue }
            var draft = StepDraft(kind: .review, at: review.at, source: PRSource(kind: .review, ref: String(review.id), url: review.url))
            draft.by = review.by
            draft.ghost = review.by == nil
            draft.state = state
            draft.said = review.body.isEmpty ? nil : review.body
            draft.review = review.id
            draft.commit = review.commit
            drafts.append(draft)
        }
        for comment in g.comments {
            var draft = StepDraft(kind: .comment, at: comment.at, source: PRSource(kind: .issueComment, ref: String(comment.id), url: comment.url))
            draft.by = comment.by
            draft.ghost = comment.by == nil
            draft.said = comment.body
            draft.comment = comment.id
            draft.edits = try await commentEdits(node: comment.node)
            drafts.append(draft)
        }

        // Iterations of host steps: one past the force pushes at or before them.
        let pushes = drafts.filter { $0.kind == .forcePush }.compactMap { draft in draft.push.map { (draft.date, $0) } }
        for index in drafts.indices where drafts[index].basis == .host {
            if let push = drafts[index].push { drafts[index].iteration = push + 1; continue }
            drafts[index].iteration = 1 + pushes.filter { $0.0 <= drafts[index].date }.count
        }

        steps = order(drafts)
        number()
    }

    /// (time, kind order, source), then the two moves, then opened first.
    func order(_ drafts: [StepDraft]) -> [StepDraft] {
        var sorted = drafts.sorted { a, b in
            if a.date != b.date { return a.date < b.date }
            if a.kind.order != b.kind.order { return a.kind.order < b.kind.order }
            return a.source.ref < b.source.ref
        }
        // A replaced commit never after the force push that replaced it.
        for (j, range) in layer.iterations.enumerated() where j < layer.afters.count {
            let kept = Set(layer.afters[j].commits)
            for sha in range.commits where !kept.contains(sha) {
                guard let at = sorted.firstIndex(where: { $0.commit == sha && $0.basis == .committed }),
                      let push = sorted.firstIndex(where: { $0.kind == .forcePush && $0.push == j + 1 }), at > push else { continue }
                let moved = sorted.remove(at: at)
                sorted.insert(moved, at: push)
            }
        }
        // A commit never before its parent's step.
        var changed = true
        var rounds = 0
        while changed && rounds < sorted.count + 1 {
            changed = false
            rounds += 1
            for index in sorted.indices where sorted[index].basis == .committed {
                for parent in sorted[index].parents ?? [] {
                    guard let at = sorted.firstIndex(where: { $0.commit == parent && $0.basis == .committed }), at > index else { continue }
                    let moved = sorted.remove(at: index)
                    sorted.insert(moved, at: at)
                    changed = true
                    break
                }
                if changed { break }
            }
        }
        if let opened = sorted.firstIndex(where: { $0.kind == .opened }), opened > 0 {
            sorted.insert(sorted.remove(at: opened), at: 0)
        }
        return sorted
    }

    /// Hunk ids for each step's own hunks and its review comments' anchored hunks.
    func number() {
        for (index, draft) in steps.enumerated() {
            let id = index + 1
            var ids: [Int] = []
            for file in draft.files where !file.binary {
                for hunk in file.hunks { ids.append(book.id(draft.hunkKind, step: id, path: file.path, text: HunkBook.text(hunk))) }
            }
            if let review = draft.review {
                for comment in gathered.reviewComments where comment.reviewId == review {
                    let hunk = book.id(.anchored, step: id, path: comment.path ?? "", text: comment.diffHunk ?? "")
                    commentHunks[comment.id] = hunk
                    if !ids.contains(hunk) { ids.append(hunk) }
                }
            }
            stepHunks[id] = ids
        }
    }

    /// The body's revisions, oldest first: each edit's text, or the body alone when it was never edited.
    func bodyRevisions() -> [(text: String, at: String, by: String?, id: String, deleted: Bool)] {
        let header = gathered.header
        let nodes = (header?.userContentEdits?.nodes ?? []).sorted { Dates.instant($0.editedAt ?? $0.createdAt) < Dates.instant($1.editedAt ?? $1.createdAt) }
        guard !nodes.isEmpty else {
            return [(TextDiff.lf(header?.body ?? gathered.pull.body ?? ""), header?.createdAt ?? gathered.pull.createdAt ?? "",
                     header?.author?.login ?? gathered.pull.user?.login, "body", false)]
        }
        return nodes.enumerated().map { index, node in
            (TextDiff.lf(node.diff ?? ""), node.editedAt ?? node.createdAt ?? "", node.editor?.login, node.id ?? "edit-\(index)",
             node.deletedAt != nil)
        }
    }

    /// A comment's edits after its first revision, each as a diff from the one before.
    func commentEdits(node: String?) async throws -> [PREdit]? {
        guard let node, let nodes = gathered.edits?.byNode[node]?.nodes, nodes.count > 1 else { return nil }
        let sorted = nodes.sorted { Dates.instant($0.editedAt ?? $0.createdAt) < Dates.instant($1.editedAt ?? $1.createdAt) }
        var out: [PREdit] = []
        for index in sorted.indices.dropFirst() {
            let edit = sorted[index]
            let deleted = edit.deletedAt != nil
            let diff = deleted ? "" : try await texts.diff(sorted[index - 1].diff ?? "", edit.diff ?? "")
            out.append(PREdit(at: edit.editedAt ?? edit.createdAt ?? "", by: edit.editor?.login, deleted: deleted ? true : nil, diff: diff))
        }
        return out
    }

    func closingIssues() -> [HeaderRecord.Closing.Node] { gathered.header?.closingIssuesReferences?.nodes ?? [] }

    /// `o/r` when it is not this repository.
    func otherRepository(_ name: String?) -> String? {
        guard let name, name.lowercased() != repository.lowercased() else { return nil }
        return name
    }
}
