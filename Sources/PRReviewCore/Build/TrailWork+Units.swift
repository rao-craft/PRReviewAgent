//  WHAT: The trail put together: final hunks numbered first, decisions ordered and numbered with their links, files
//        with who shaped and wrote each hunk, the gaps in order, each unit with the gaps that name it, the index rows,
//        the anchors a link resolves against, and the counts.

import Foundation

extension TrailWork {
    /// Final hunks take the first ids.
    func registerFinal() {
        guard let final = layer.final else { return }
        finalHunks = final.files.map { file in
            file.binary ? [] : file.hunks.map { book.id(.final, step: nil, path: file.path, text: HunkBook.text($0)) }
        }
    }

    /// Decisions by (opening step, kind order, path, line, basis), numbered; returns draft index → id.
    func numberDecisions() -> [Int: Int] {
        let kinds = DecisionKind.allCases, bases = DecisionBasis.allCases
        let order = decisions.indices.sorted { a, b in
            let x = decisions[a], y = decisions[b]
            if x.step != y.step { return x.step < y.step }
            let kx = kinds.firstIndex(of: x.kind)!, ky = kinds.firstIndex(of: y.kind)!
            if kx != ky { return kx < ky }
            if (x.about?.path ?? "") != (y.about?.path ?? "") { return (x.about?.path ?? "") < (y.about?.path ?? "") }
            if (x.about?.line ?? 0) != (y.about?.line ?? 0) { return (x.about?.line ?? 0) < (y.about?.line ?? 0) }
            let bx = bases.firstIndex(of: x.basis)!, by = bases.firstIndex(of: y.basis)!
            if bx != by { return bx < by }
            return a < b
        }
        var ids: [Int: Int] = [:]
        for (position, index) in order.enumerated() { ids[index] = position + 1 }
        return ids
    }

    func links(_ index: Int, ids: [Int: Int]) -> [PRLink] {
        var out: [PRLink] = []
        let decision = decisions[index]
        for (other, candidate) in decisions.enumerated() where other != index {
            guard let id = ids[other] else { continue }
            if let a = decision.about, let b = candidate.about, a.path == b.path, a.commit == b.commit,
               (a.line...(a.end ?? a.line)).overlaps(b.line...(b.end ?? b.line)) {
                out.append(PRLink(decision: id, basis: .sameLines))
            } else if !decision.anchored.isEmpty, !Set(decision.anchored).isDisjoint(with: candidate.anchored) {
                out.append(PRLink(decision: id, basis: .sameLines))
            }
            if decision.step == candidate.step { out.append(PRLink(decision: id, basis: .sameCommit)) }
            let request = decision.kind == .request ? decision : candidate.kind == .request ? candidate : nil
            let thread = decision.kind == .thread ? decision : candidate.kind == .thread ? candidate : nil
            if let request, let thread, let review = request.review, let root = thread.thread,
               gathered.reviewComments.first(where: { $0.id == root })?.reviewId == review {
                out.append(PRLink(decision: id, basis: .sameThread))
            }
        }
        return out.sorted { ($0.decision, $0.basis.rawValue) < ($1.decision, $1.basis.rawValue) }
    }

    func assemble() throws -> KeptTrail {
        let g = gathered
        let pull = g.pull
        let ids = numberDecisions()
        let byID = ids.sorted { $0.value < $1.value }.map(\.key)

        // Gaps that name decisions or steps, now that both have ids.
        for (index, gap) in pendingGaps { var gap = gap; gap.decisions = [ids[index]].compactMap { $0 }; addGap(gap) }
        let resolved = resolvedThreads.compactMap { ids[$0] }.sorted()
        if !resolved.isEmpty { addGap(PRGap(kind: .resolutionTime, decisions: resolved)) }
        let unanchored = decisions.indices.filter { decisions[$0].kind == .thread && decisions[$0].anchored.isEmpty }.compactMap { ids[$0] }.sorted()
        if !unanchored.isEmpty { addGap(PRGap(kind: .unanchored, decisions: unanchored)) }
        let ghosts = steps.indices.filter { steps[$0].ghost }.map { $0 + 1 }
        if !ghosts.isEmpty { addGap(PRGap(kind: .ghost, steps: ghosts)) }
        let deleted = steps.indices.filter { (steps[$0].edits ?? []).contains { $0.deleted == true } }.map { $0 + 1 }
        if !deleted.isEmpty { addGap(PRGap(kind: .deletedEdit, steps: deleted)) }
        if !g.signedIn {
            let threads = anonymousThreads.compactMap { ids[$0] }.sorted()
            let pushes = steps.indices.filter { steps[$0].kind == .forcePush }.map { $0 + 1 }
            let records = (g.history.unread ?? []).filter { $0.why == "anonymous" }.compactMap { RecordName(rawValue: $0.record) }
            gaps.removeAll { $0.kind == .anonymous }
            addGap(PRGap(kind: .anonymous, steps: pushes.isEmpty ? nil : pushes, decisions: threads.isEmpty ? nil : threads,
                         records: records.isEmpty ? nil : records))
        }
        // Unserved and lost heads name the force push that replaced them.
        for index in gaps.indices where (gaps[index].kind == .unserved || gaps[index].kind == .lost) && gaps[index].steps == nil {
            if let said = gaps[index].said, let push = g.pushes.first(where: { item in item.item.before.map { said.contains($0) || said.contains(String($0.prefix(7))) } ?? false }),
               let step = step(ofPush: push.index) {
                gaps[index].steps = [step]
            } else if let push = g.pushes.first(where: { $0.item.before == nil }), let step = step(ofPush: push.index), gaps[index].kind == .lost {
                gaps[index].steps = [step]
            }
        }

        // Files.
        var files: [PRFile] = []
        var unstated: [String: [Int]] = [:]
        let pr = Set(prCommits)
        if let final = layer.final {
            for (f, file) in final.files.enumerated() {
                var fileHunks: [PRFileHunk] = []
                for (h, hunk) in file.hunks.enumerated() where f < finalHunks.count && h < finalHunks[f].count {
                    let id = finalHunks[f][h]
                    let key = KeptGit.Final.key(f, h)
                    var shaping = (final.shaping[key] ?? []).map(\.commit)
                    if hunk.newCount == 0 {
                        let removed = Set(hunk.removedText)
                        shaping = prCommits.filter { sha in
                            gathered.change(sha).contains { $0.path == file.path && $0.hunks.contains { !Set($0.removedText).isDisjoint(with: removed) } }
                        }
                    }
                    let shapedBy = Array(Set(shaping.filter { pr.contains($0) }.compactMap { step(ofCommit: $0) })).sorted()
                    let anchored = decisions.indices.filter { decisions[$0].anchored.contains(id) }.compactMap { ids[$0] }.sorted()
                    let base = (final.writers[key] ?? []).map { run in
                        PRBaseCommit(commit: String(run.commit.prefix(7)), said: run.summary, by: run.author, at: Dates.day(epoch: run.time),
                                     line: run.line, end: run.end, pull: Self.pullNumber(run.summary))
                    }
                    let said = hunkSaid[id] ?? []
                    fileHunks.append(PRFileHunk(hunk: book.hunk(id), shapedBy: shapedBy, decisions: anchored, base: base, said: said))
                    let bodies = shaping.contains { gathered.commit($0)?.hasBody == true }
                    if said.isEmpty, (fileSaid[file.path] ?? []).isEmpty, anchored.isEmpty, !bodies { unstated[file.path, default: []].append(id) }
                }
                let touching = steps.indices.filter { index in
                    [.commit, .mergeIn].contains(steps[index].kind) && steps[index].files.contains { $0.path == file.path || $0.oldPath == file.oldPath }
                }.map { $0 + 1 }
                let evidence = (fileEvidence[file.path] ?? []).enumerated().map { $0.element.numbered($0.offset + 1) }
                let said = fileSaid[file.path]
                files.append(PRFile(path: file.path, status: file.status, was: file.was, binary: file.binary ? true : nil, steps: touching,
                                    said: (said ?? []).isEmpty ? nil : said, hunks: fileHunks, evidence: evidence))
            }
        }
        files.sort { Array($0.path.utf8).lexicographicallyPrecedes(Array($1.path.utf8)) }
        let wholly = files.filter { file in !file.hunks.isEmpty && (unstated[file.path]?.count ?? 0) == file.hunks.count }.map(\.path)
        var looked: [SourceKind] = []
        for scanned in scannedTexts() where !looked.contains(scanned.source.kind) { looked.append(scanned.source.kind) }
        looked.sort { SourceKind.allCases.firstIndex(of: $0)! < SourceKind.allCases.firstIndex(of: $1)! }
        // Differs: GitHub's counts against G8.
        if let final = layer.final {
            let additions = final.counts.values.map(\.additions).reduce(0, +), deletions = final.counts.values.map(\.deletions).reduce(0, +)
            var said: [String] = []
            if let changed = pull.changedFiles, changed != final.files.count { said.append("changed_files \(changed), git \(final.files.count)") }
            if let a = pull.additions, a != additions { said.append("additions \(a), git \(additions)") }
            if let d = pull.deletions, d != deletions { said.append("deletions \(d), git \(deletions)") }
            if let listed = g.files?.items.count, listed != final.files.count, pull.changedFiles == nil || listed != pull.changedFiles {
                said.append("files.json \(listed), git \(final.files.count)")
            }
            if !said.isEmpty { addGap(PRGap(kind: .differs, said: said.joined(separator: "; "))) }
        }
        let sortedGaps = gaps.sorted { a, b in
            let ka = GapKind.allCases.firstIndex(of: a.kind)!, kb = GapKind.allCases.firstIndex(of: b.kind)!
            if ka != kb { return ka < kb }
            return Self.firstID(a) < Self.firstID(b)
        }
        var trailGaps = sortedGaps
        if !wholly.isEmpty { trailGaps.append(PRGap(kind: .unstated, paths: wholly, looked: looked)) }
        trailGaps.sort { GapKind.allCases.firstIndex(of: $0.kind)! < GapKind.allCases.firstIndex(of: $1.kind)! }

        // Decisions in full.
        var full: [PRDecision] = []
        for (position, index) in byID.enumerated() {
            let draft = decisions[index]
            let evidence = draft.evidence.enumerated().map { $0.element.numbered($0.offset + 1) }
            var hunks: [PRHunk] = []
            for hunk in draft.hunks where !hunks.contains(hunk) { hunks.append(hunk) }
            full.append(PRDecision(id: position + 1, kind: draft.kind, basis: draft.basis, by: draft.by, step: draft.step, url: draft.url,
                                   about: draft.about, outcome: draft.outcome, evidence: evidence, hunks: hunks, links: links(index, ids: ids),
                                   steps: draft.steps.isEmpty ? [draft.step] : draft.steps))
        }

        // Steps in full.
        var full_steps: [PRStep] = []
        for (index, draft) in steps.enumerated() {
            let id = index + 1
            let hunks = (stepHunks[id] ?? []).map { book.hunk($0) }
            let comments: [PRReviewComment]? = draft.review.map { review in
                gathered.reviewComments.filter { $0.reviewId == review }.map { comment in
                    let root = comment.replyTo ?? comment.id
                    let thread = decisions.indices.first { decisions[$0].thread == root }.flatMap { ids[$0] }
                    return PRReviewComment(path: comment.path ?? "", line: comment.line ?? comment.originalLine,
                                           end: comment.startLine.map { _ in comment.line ?? comment.originalLine ?? 0 },
                                           side: (comment.side ?? "RIGHT").uppercased() == "LEFT" ? .old : .new, said: TextDiff.lf(comment.body ?? ""),
                                           url: comment.htmlUrl ?? "", hunk: commentHunks[comment.id] ?? 0, decision: thread,
                                           reply: comment.replyTo != nil ? true : nil)
                }
            }
            let named = full.filter { $0.steps.contains(id) || $0.step == id }.map(\.id)
            let follows = touched.filter { $0.0 == id }.compactMap { ids[$0.1] }.filter { full[$0 - 1].step < id }.sorted()
            var line = draft
            line.said = draft.said.map(TextDiff.lf)
            full_steps.append(PRStep(id: id, kind: draft.kind, at: draft.at, basis: draft.basis, by: draft.by, author: draft.author,
                                     iteration: draft.iteration, source: draft.source, said: line.said, was: draft.was, state: draft.state,
                                     commit: draft.commit, parents: draft.parents, checks: draft.checks, edits: draft.edits,
                                     comments: (comments ?? []).isEmpty ? nil : comments, closes: draft.closes, hunks: hunks,
                                     mentions: mentions[id], follows: follows.isEmpty ? nil : follows, decisions: named))
        }

        // Iterations.
        let created = pull.createdAt ?? g.header?.createdAt
        func row(_ step: PRStep) -> PRStepLine {
            let (said, cut) = Self.lead(step.kind == .title ? step.said : (step.kind == .body ? nil : step.said))
            let n = step.kind == .review ? gathered.reviewComments.filter { $0.reviewId == Int(step.source.ref) }.count : nil
            return PRStepLine(id: step.id, kind: step.kind, by: step.by, day: Dates.days(from: created, to: step.at), said: said, cut: cut,
                              state: step.state, n: n, checks: step.kind == .commit || step.kind == .mergeIn ? Self.state(step.checks) : nil,
                              type: step.kind == .other ? draftType(step.id) : nil)
        }
        var iterations: [PRIteration] = []
        var lines: [PRIterationLine] = []
        let count = max(layer.iterations.count, g.heads.count, 1)
        for n in 1...count {
            let range = n - 1 < layer.iterations.count ? layer.iterations[n - 1] : nil
            let members = full_steps.filter { $0.iteration == n }
            let commits = members.filter { $0.kind == .commit || $0.kind == .mergeIn }
                .map { PRCommitLine(step: $0.id, commit: String(($0.commit ?? "").prefix(7)), said: gathered.commit($0.commit ?? "")?.subject ?? "") }
            var rewrite: PRRewrite?
            var counts: PRRewriteCounts?
            if n >= 2, let push = g.pushes.first(where: { $0.index == n - 1 }), let at = step(ofPush: n - 1) {
                let kept = n - 2 < layer.pushes.count ? layer.pushes[n - 2] : nil
                let pairs = (kept?.rangeDiff?.pairs ?? []).map { pair -> PRPair in
                    let decision = full.first { d in
                        d.step == at && decisions[byID[d.id - 1]].pair.contains { $0 == pair.old || $0 == pair.new } && [.rewrite, .drop].contains(d.kind)
                    }?.id
                    return PRPair(old: pair.old.map { String($0.prefix(7)) }, new: pair.new.map { String($0.prefix(7)) }, mark: pair.mark,
                                  said: pair.subject, decision: decision)
                }
                let interdiffs = full.filter { $0.step == at }.flatMap(\.hunks).filter { $0.kind == .interdiff }.map { hunk -> PRHunk in
                    var plain = hunk; plain.role = nil; return plain
                }
                rewrite = PRRewrite(step: at, by: push.item.actor, at: push.item.at ?? "", before: push.item.before, after: push.item.after,
                                    pairs: pairs, interdiffs: interdiffs)
                if let ranged = kept?.rangeDiff?.pairs {
                    counts = PRRewriteCounts(step: at, same: ranged.filter { $0.mark == .same }.count, changed: ranged.filter { $0.mark == .changed }.count,
                                             dropped: ranged.filter { $0.mark == .dropped }.count, added: ranged.filter { $0.mark == .added }.count)
                } else {
                    counts = PRRewriteCounts(step: at)
                }
            }
            let head = range?.head ?? (n - 1 < g.heads.count ? g.heads[n - 1] : nil)
            let served = range?.served ?? false
            let restCount = g.rest.filter { $0.iteration == n }.count
            iterations.append(PRIteration(n: n, head: head, base: layer.base, mergeBase: range?.mergeBase, served: served,
                                          steps: members.map(row), commits: commits, rewrite: rewrite))
            lines.append(PRIterationLine(n: n, head: head.map { String($0.prefix(7)) }, first: members.first?.id, last: members.last?.id,
                                         commits: served ? (range?.commits.count ?? 0) : restCount, served: served, rewrite: counts))
        }

        // The pull request.
        let merged = pull.merged == true || g.history.pull?.state == "merged"
        let state: PullState = merged ? .merged : (pull.state == "closed" ? .closed : .open)
        var ended: PREnded?
        if merged {
            let how: EndHow
            switch g.history.pull?.merged?.kind {
            case "merge": how = .merged
            case "squash": how = .squashed
            case "rebase": how = .rebased
            default: how = .unknown
            }
            ended = PREnded(at: Dates.day(pull.mergedAt ?? g.history.pull?.merged?.at), by: pull.mergedBy?.login ?? g.history.pull?.merged?.by,
                            how: how, commit: pull.mergeCommitSha.map { String($0.prefix(7)) })
        } else if state == .closed {
            let closer = steps.last { $0.kind == .closed }?.by
            ended = PREnded(at: Dates.day(pull.closedAt ?? g.history.pull?.closed?.at), by: closer, how: .closed, commit: nil)
        }
        let linked = linkedIssues()
        var closes: [PRClosed] = closingIssues().map { issue in
            PRClosed(number: issue.number, title: issue.title ?? "", state: (issue.state ?? "open").lowercased(),
                     repository: otherRepository(issue.repository?.nameWithOwner), basis: linked.contains(issue.number) ? .linked : .keyword)
        }
        for number in linked where !closes.contains(where: { $0.number == number }) {
            let item = g.events.last { $0.kind == .link && $0.named?.number == number }
            closes.append(PRClosed(number: number, title: item?.named?.title ?? "", state: (item?.named?.state ?? "open").lowercased(),
                                   repository: otherRepository(item?.named?.repository), basis: .linked))
        }
        let body = TextDiff.lf(pull.body ?? g.header?.body ?? "")
        let (said, cut) = Self.cut(body, 240)
        let finalCounts = layer.final?.counts.values
        let size = PRSize(commits: layer.iterations.last?.commits.count ?? 0, files: layer.final?.files.count ?? 0,
                          additions: finalCounts?.map(\.additions).reduce(0, +) ?? 0, deletions: finalCounts?.map(\.deletions).reduce(0, +) ?? 0)
        let read = PRRead(readAs: ReadAs(rawValue: g.access.readAs ?? "anonymous") ?? .anonymous, user: g.access.user,
                          visibility: g.access.visibility.flatMap(Visibility.init(rawValue:)))
        let endAt = merged ? (pull.mergedAt ?? g.history.pull?.merged?.at) : (state == .closed ? pull.closedAt : pull.updatedAt)
        let pr_ = PRPull(url: pullURL, title: pull.title ?? g.history.pull?.title ?? "", state: state, draft: pull.draft == true,
                         author: pull.user?.login, base: pull.base?.ref ?? g.history.pull?.base?.ref ?? "",
                         branch: pull.head?.ref ?? g.history.pull?.head?.ref ?? "", opened: Dates.day(created),
                         days: Dates.days(from: created, to: endAt), size: size, said: said ?? "", cut: cut, read: read, closes: closes,
                         ended: ended, viewer: viewer(full_steps: full_steps))

        // Units with their gaps.
        func gapsNaming(step id: Int) -> [PRGap] { sortedGaps.filter { $0.steps?.contains(id) == true } }
        func gapsNaming(decision id: Int) -> [PRGap] { sortedGaps.filter { $0.decisions?.contains(id) == true } }
        let stepUnits = full_steps.map { KeptUnit(value: $0, gaps: gapsNaming(step: $0.id)) }
        let decisionUnits = full.map { KeptUnit(value: $0, gaps: gapsNaming(decision: $0.id)) }
        let fileUnits = files.map { file -> KeptUnit<PRFile> in
            var named = sortedGaps.filter { $0.paths?.contains(file.path) == true }
            if let ids = unstated[file.path] { named.append(PRGap(kind: .unstated, paths: [file.path], hunks: ids, looked: looked)) }
            return KeptUnit(value: file, gaps: named)
        }
        let iterationUnits = iterations.map { iteration -> KeptUnit<PRIteration> in
            let ids = Set(iteration.steps.map(\.id))
            return KeptUnit(value: iteration, gaps: sortedGaps.filter { !Set($0.steps ?? []).isDisjoint(with: ids) })
        }

        // Anchors.
        var anchors = KeptAnchors()
        for comment in gathered.reviewComments {
            guard let at = comment.reviewId.flatMap(step(ofReview:)) else { continue }
            let root = comment.replyTo ?? comment.id
            let thread = decisions.indices.first { decisions[$0].thread == root }.flatMap { ids[$0] }
            anchors.comments[String(comment.id)] = KeptAnchors.Comment(step: at, decision: thread, hunk: commentHunks[root] ?? commentHunks[comment.id])
        }
        for step in full_steps {
            if step.kind == .comment { anchors.issueComments[step.source.ref] = KeptAnchors.Issue(step: step.id) }
            if step.kind == .review {
                let request = full.first { $0.kind == .request && $0.step == step.id }?.id
                anchors.reviews[step.source.ref] = KeptAnchors.Review(step: step.id, decision: request)
            }
            if step.kind == .commit || step.kind == .mergeIn, let sha = step.commit {
                anchors.commits[sha] = KeptAnchors.Commit(step: step.id, iteration: step.iteration)
            }
        }

        let counts = PRCounts(steps: full_steps.count, minor: full_steps.filter { !$0.kind.main }.count, decisions: full.count,
                              files: files.count, hunks: book.hunks.count,
                              evidence: full.map(\.evidence.count).reduce(0, +) + files.map(\.evidence.count).reduce(0, +))
        let trail = PRTrail(id: "", repository: repository, number: g.number, head: g.head, updated: pull.updatedAt ?? "", counts: counts)
        let index = KeptIndex(trail: trail, pull: pr_, iterations: lines,
                              decisions: full.map { PRDecisionLine(id: $0.id, kind: $0.kind, by: $0.by, step: $0.step, about: $0.about?.row, outcome: $0.outcome.map(\.fact)) },
                              gaps: trailGaps, steps: full_steps.filter { $0.kind.main }.map(row), files: files.map(\.path))
        var kept = KeptTrail(id: "", repository: repository, number: g.number, head: g.head, base: layer.base,
                             mergeBase: layer.iterations.last?.mergeBase, updated: pull.updatedAt ?? "", state: state, index: index,
                             steps: stepUnits, decisions: decisionUnits, files: fileUnits, iterations: iterationUnits, anchors: anchors)
        kept.name()
        return kept
    }

    func draftType(_ id: Int) -> String? { steps[id - 1].type }

    /// Issues a connected step names and no later disconnect does.
    func linkedIssues() -> [Int] {
        var linked: [Int] = []
        for item in gathered.events {
            guard let number = item.named?.number, item.named?.isPull != true else { continue }
            if item.kind == .link, !linked.contains(number) { linked.append(number) }
            if item.kind == .unlink { linked.removeAll { $0 == number } }
        }
        return linked
    }

    func viewer(full_steps: [PRStep]) -> PRViewer? {
        guard gathered.signedIn, let login = gathered.access.user else { return nil }
        var roles: [ViewerRole] = []
        if gathered.pull.user?.login == login { roles.append(.author) }
        if gathered.reviews.contains(where: { $0.by == login && $0.state != .commented }) { roles.append(.reviewer) }
        if gathered.comments.contains(where: { $0.by == login }) || gathered.reviewComments.contains(where: { $0.user?.login == login })
            || gathered.reviews.contains(where: { $0.by == login && $0.state == .commented }) { roles.append(.commenter) }
        if gathered.events.contains(where: { $0.kind == .request && $0.requested == login }) { roles.append(.requested) }
        if gathered.events.contains(where: { $0.kind == .assign && $0.assignee == login }) { roles.append(.assignee) }
        if gathered.pull.mergedBy?.login == login { roles.append(.merger) }
        return PRViewer(login: login, roles: roles)
    }

    /// `(#n)` at a subject's end, or `Merge pull request #n`.
    static func pullNumber(_ subject: String) -> Int? {
        if let range = subject.range(of: #"\(#([0-9]+)\)$"#, options: .regularExpression) {
            return Int(subject[range].dropFirst(2).dropLast())
        }
        if let range = subject.range(of: #"^Merge pull request #[0-9]+"#, options: .regularExpression) {
            return Int(subject[range].split(separator: "#").last ?? "")
        }
        return nil
    }

    static func firstID(_ gap: PRGap) -> Int { gap.steps?.first ?? gap.decisions?.first ?? gap.hunks?.first ?? 0 }
}
