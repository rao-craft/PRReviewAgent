//  WHAT: The decisions fixed rules find beside threads and checks: a changes request and what followed it; a fixup or
//        squash commit, a commit that rewrote or removed lines an earlier one added (blame), a pair a force push
//        changed, folded or dropped (range-diff, fold); a revert by message or by patch; a rebase or a merge of the
//        base; a title, base or body change; and how the pull request ended.

import Foundation

extension TrailWork {
    func requestDecisions() {
        for review in gathered.reviews where review.state == .changes {
            guard let opened = step(ofReview: review.id) else { continue }
            var decision = DecisionDraft(kind: .request, basis: .changesRequested, by: review.by, step: opened)
            decision.review = review.id
            decision.url = review.url
            let next = gathered.reviews
                .filter { $0.by == review.by && ($0.state == .approved || $0.state == .changes) }
                .compactMap { other in step(ofReview: other.id).map { (other, $0) } }
                .filter { $0.1 > opened }
                .min { $0.1 < $1.1 }
            let limit = next?.1 ?? steps.count + 1
            if let pushed = steps.indices.first(where: { $0 + 1 > opened && $0 + 1 < limit && [.commit, .forcePush, .mergeIn].contains(steps[$0].kind) }) {
                decision.outcome.append(PROutcome(fact: .pushed, step: pushed + 1))
            } else {
                decision.outcome.append(PROutcome(fact: .noPush))
            }
            let dismissal = steps.firstIndex { $0.kind == .dismissed && dismissedReview($0) == review.id }
            if let dismissal, dismissal + 1 < limit {
                decision.outcome.append(PROutcome(fact: .dismissed, step: dismissal + 1))
                if let said = steps[dismissal].said {
                    decision.evidence.append(EvidenceDraft(step: dismissal + 1, by: steps[dismissal].by, at: steps[dismissal].at,
                                                           source: steps[dismissal].source, quote: said))
                }
            } else if let (other, at) = next {
                decision.outcome.append(other.state == .approved
                    ? PROutcome(fact: .approved, step: at, by: other.by, commit: other.commit.map { String($0.prefix(7)) })
                    : PROutcome(fact: .requestedAgain, step: at, by: other.by))
            } else {
                decision.outcome.append(PROutcome(fact: .open))
            }
            if !review.body.isEmpty {
                decision.evidence.insert(EvidenceDraft(step: opened, by: review.by, at: review.at,
                                                       source: PRSource(kind: .review, ref: String(review.id), url: review.url), quote: review.body), at: 0)
            }
            decision.steps = Array(Set([opened] + decision.outcome.compactMap(\.step))).sorted()
            decisions.append(decision)
        }
    }

    func rewriteDecisions() {
        let pr = prCommits
        var fixups: Set<String> = []
        // Fixup, squash and amend commits.
        for sha in pr {
            guard let commit = gathered.commit(sha), let iteration = layer.iteration(of: sha), let opened = step(ofCommit: sha) else { continue }
            let subject = commit.subject
            guard let prefix = ["fixup! ", "squash! ", "amend! "].first(where: { subject.hasPrefix($0) }) else { continue }
            let target = String(subject.dropFirst(prefix.count))
            let earlier = pr.prefix { $0 != sha }.filter { layer.iteration(of: $0) == iteration && gathered.commit($0)?.subject == target }
            guard let a = earlier.last else { continue }
            fixups.insert(a + ">" + sha)
            let lines = linesOf(a, removedBy: sha) ?? gathered.change(sha).flatMap(\.hunks).flatMap(\.removed).count
            var decision = DecisionDraft(kind: .rewrite, basis: .fixup, by: draft(opened).by, step: opened)
            decision.outcome = [PROutcome(fact: .rewritten, step: opened, commit: String(sha.prefix(7)), lines: lines)]
            decision.evidence = [message(a), message(sha)].compactMap { $0 }
            let paths = Set(gathered.change(sha).map(\.path))
            decision.hunks = hunks(of: a, role: .introduced, paths: paths) + hunks(of: sha, role: .changed)
            decision.pair = [a, sha]
            decision.steps = [step(ofCommit: a), opened].compactMap { $0 }
            decisions.append(decision)
        }
        // Blame: C removed lines A added.
        for sha in pr {
            guard let origins = layer.origins[sha], let opened = step(ofCommit: sha), let iteration = layer.iteration(of: sha) else { continue }
            var byCommit: [String: (lines: Int, adds: Bool, paths: Set<String>)] = [:]
            for origin in origins {
                let file = gathered.change(sha).first { $0.oldPath == origin.path }
                let hunk = file?.hunks.first { $0.removed.contains(origin.line) }
                for run in origin.runs where run.commit != sha && layer.iteration(of: run.commit) == iteration {
                    var entry = byCommit[run.commit] ?? (0, false, [])
                    entry.lines += run.end - run.line + 1
                    entry.adds = entry.adds || !(hunk?.added.isEmpty ?? true)
                    entry.paths.insert(file?.path ?? origin.path)
                    byCommit[run.commit] = entry
                }
            }
            for a in pr where byCommit[a] != nil {
                guard let entry = byCommit[a], !fixups.contains(a + ">" + sha), reverts(sha) != a else { continue }
                var decision = DecisionDraft(kind: entry.adds ? .rewrite : .drop, basis: .blame, by: draft(opened).by, step: opened)
                decision.outcome = [PROutcome(fact: entry.adds ? .rewritten : .removed, step: opened, commit: String(sha.prefix(7)), lines: entry.lines)]
                decision.evidence = [message(a), message(sha)].compactMap { $0 }
                decision.hunks = hunks(of: a, role: .introduced, paths: entry.paths) + hunks(of: sha, role: entry.adds ? .changed : .removed, paths: entry.paths)
                decision.pair = [a, sha]
                decision.steps = [step(ofCommit: a), opened].compactMap { $0 }
                decisions.append(decision)
            }
        }
        // Range-diff and fold, per force push.
        for (index, push) in layer.pushes.enumerated() {
            guard let pairs = push.rangeDiff?.pairs, let opened = step(ofPush: index + 1) else { continue }
            let by = draft(opened).by
            for pair in pairs {
                switch pair.mark {
                case .changed:
                    guard let old = pair.old, let new = pair.new else { continue }
                    var decision = DecisionDraft(kind: .rewrite, basis: .rangeDiff, by: by, step: opened)
                    decision.outcome = [PROutcome(fact: .rewritten, step: opened, commit: String(new.prefix(7)))]
                    decision.evidence = [message(old), message(new)].compactMap { $0 }
                    if let interdiff = pair.interdiff {
                        let id = book.id(.interdiff, step: opened, path: Self.interdiffPath(interdiff), text: interdiff)
                        decision.hunks = [book.hunk(id, role: .interdiff)]
                    }
                    decision.pair = [old, new]
                    decision.steps = [step(ofCommit: old), opened, step(ofCommit: new)].compactMap { $0 }
                    decisions.append(decision)
                case .dropped:
                    guard let old = pair.old else { continue }
                    let fold = push.folds[old]
                    let folded = fold?.folded == true
                    var decision = DecisionDraft(kind: folded ? .rewrite : .drop, basis: folded ? .fold : .rangeDiff, by: by, step: opened)
                    decision.outcome = folded ? [PROutcome(fact: .folded, step: opened)] : [PROutcome(fact: .gone, step: opened)]
                    if let survives = fold?.survives, survives > 0, !folded { decision.outcome.append(PROutcome(fact: .survives, lines: survives)) }
                    decision.evidence = [message(old)].compactMap { $0 }
                    decision.hunks = hunks(of: old, role: folded ? .changed : .removed)
                    decision.pair = [old]
                    decision.steps = [step(ofCommit: old), opened].compactMap { $0 }
                    decisions.append(decision)
                default: continue
                }
            }
        }
    }

    /// The lines of `a` that `c` removed, from G6.
    func linesOf(_ a: String, removedBy c: String) -> Int? {
        let lines = (layer.origins[c] ?? []).flatMap(\.runs).filter { $0.commit == a }.map { $0.end - $0.line + 1 }.reduce(0, +)
        return lines > 0 ? lines : nil
    }

    /// The first `## <path> ##` an interdiff names.
    static func interdiffPath(_ text: String) -> String {
        for line in text.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("## "), trimmed.hasSuffix(" ##"), trimmed.count > 6 {
                return String(trimmed.dropFirst(3).dropLast(3))
            }
        }
        return ""
    }

    /// The PR commit (or cited base commit) `sha`'s message says it reverts.
    func reverts(_ sha: String) -> String? {
        guard let message = gathered.commit(sha)?.message, let target = GitLayer.reverted(message) else { return nil }
        return prCommits.first { $0.hasPrefix(target) } ?? layer.cited.keys.first { $0.hasPrefix(target) }
    }

    func revertDecisions() {
        let pr = prCommits
        var named: Set<String> = []
        for sha in pr {
            guard let target = reverts(sha), let opened = step(ofCommit: sha) else { continue }
            named.insert(sha)
            decisions.append(revert(target, by: sha, opened: opened, basis: .revertMessage))
        }
        for (index, sha) in pr.enumerated() where !named.contains(sha) {
            guard let reverse = layer.patchIDs[sha]?.reverse, let opened = step(ofCommit: sha) else { continue }
            guard let target = pr[..<index].last(where: { layer.patchIDs[$0]?.forward == reverse }) else { continue }
            decisions.append(revert(target, by: sha, opened: opened, basis: .revertPatch))
        }
    }

    func revert(_ target: String, by sha: String, opened: Int, basis: DecisionBasis) -> DecisionDraft {
        var decision = DecisionDraft(kind: .revert, basis: basis, by: draft(opened).by, step: opened)
        decision.outcome = [PROutcome(fact: .reverted, step: opened, commit: String(target.prefix(7)))]
        if let forward = layer.patchIDs[target]?.forward, let at = prCommits.firstIndex(of: sha),
           let again = prCommits[(at + 1)...].first(where: { layer.patchIDs[$0]?.forward == forward }), let restored = step(ofCommit: again) {
            decision.outcome.append(PROutcome(fact: .restored, step: restored, commit: String(again.prefix(7))))
        }
        if let cited = layer.cited[target], step(ofCommit: target) == nil {
            let read = GitReader.typed(["log", "-1", "--format=%H%x00%an%x00%aI%x00%s", String(target.prefix(7))])
            decision.evidence.append(EvidenceDraft(at: cited.authored, source: PRSource(kind: .git, ref: target, read: read),
                                                   quote: "\(cited.subject) (\(cited.author), \(cited.authored))"))
        } else if let quoted = message(target) {
            decision.evidence.append(quoted)
        }
        if let quoted = message(sha) { decision.evidence.append(quoted) }
        decision.hunks = hunks(of: target, role: .introduced) + hunks(of: sha, role: .changed)
        decision.pair = [target, sha]
        decision.steps = Array(Set([step(ofCommit: target), opened].compactMap { $0 } + decision.outcome.compactMap(\.step))).sorted()
        return decision
    }

    func syncDecisions() {
        for (index, push) in layer.pushes.enumerated() {
            guard index < layer.iterations.count, index < layer.afters.count, let opened = step(ofPush: index + 1),
                  let before = layer.iterations[index].mergeBase, let after = layer.afters[index].mergeBase, before != after else { continue }
            var decision = DecisionDraft(kind: .sync, basis: .rebase, by: draft(opened).by, step: opened)
            let clean = (push.rangeDiff?.pairs ?? []).allSatisfy { $0.mark == .same }
            decision.outcome = [PROutcome(fact: clean ? .clean : .changed, step: opened)]
            let item = draft(opened)
            decision.evidence = [EvidenceDraft(step: opened, by: item.by, at: item.at, source: item.source,
                                               quote: "\(layer.iterations[index].head ?? "") → \(layer.afters[index].head ?? "")")]
            decision.steps = [opened]
            decisions.append(decision)
        }
        for (index, draft) in steps.enumerated() where draft.kind == .mergeIn {
            guard let sha = draft.commit else { continue }
            var decision = DecisionDraft(kind: .sync, basis: .mergeIn, by: draft.by, step: index + 1)
            let resolution = layer.resolutions[sha] ?? []
            decision.outcome = [PROutcome(fact: resolution.isEmpty ? .clean : .conflicts, step: index + 1, commit: String(sha.prefix(7)))]
            for file in resolution {
                for hunk in file.hunks {
                    decision.hunks.append(book.hunk(book.id(.resolution, step: index + 1, path: file.path, text: HunkBook.text(hunk)), role: .resolution))
                }
            }
            if let quoted = message(sha) { decision.evidence = [quoted] }
            decision.steps = [index + 1]
            decisions.append(decision)
        }
    }

    func textDecisions() {
        for (index, draft) in steps.enumerated() where draft.kind == .title || draft.kind == .base {
            var decision = DecisionDraft(kind: .text, basis: draft.kind == .title ? .title : .base, by: draft.by, step: index + 1)
            decision.outcome = [PROutcome(fact: .changed, step: index + 1)]
            decision.evidence = [draft.was, draft.said].compactMap { $0 }.map {
                EvidenceDraft(step: index + 1, by: draft.by, at: draft.at, source: PRSource(kind: draft.kind == .title ? .title : .event, ref: draft.source.ref), quote: $0)
            }
            decision.steps = [index + 1]
            decisions.append(decision)
        }
        // Runs of consecutive body steps, no other main step between.
        var run: [Int] = []
        func close() {
            guard let first = run.first else { return }
            var decision = DecisionDraft(kind: .text, basis: .body, by: draft(first).by, step: first)
            decision.outcome = [PROutcome(fact: .changed, step: run.last)]
            for id in run {
                let body = draft(id)
                for edit in body.edits ?? [] {
                    decision.evidence.append(EvidenceDraft(step: id, by: edit.by, at: edit.at, source: body.source, quote: edit.diff))
                }
            }
            decision.steps = run
            decisions.append(decision)
            run = []
        }
        for (index, draft) in steps.enumerated() {
            if draft.kind == .body { run.append(index + 1) } else if draft.kind.main, !run.isEmpty { close() }
        }
        close()
    }

    func endDecision() {
        let pull = gathered.pull
        let merged = pull.merged == true || gathered.history.pull?.state == "merged"
        guard let end = (merged ? steps.lastIndex(where: { $0.kind == .merged }) : nil)
                ?? (pull.state == "closed" ? steps.lastIndex(where: { $0.kind == .closed }) : nil) else { return }
        let id = end + 1
        var decision = DecisionDraft(kind: .end, basis: merged ? .merged : .closed, by: draft(id).by, step: id)
        if merged {
            let fact: OutcomeFact
            switch gathered.history.pull?.merged?.kind {
            case "merge": fact = .merged
            case "squash": fact = .squashed
            case "rebase": fact = .rebased
            default: fact = .unknown
            }
            decision.outcome.append(PROutcome(fact: fact, step: id, by: pull.mergedBy?.login, commit: pull.mergeCommitSha.map { String($0.prefix(7)) }))
        } else {
            decision.outcome.append(PROutcome(fact: .closed, step: id, by: draft(id).by))
        }
        // A reviewer whose last approval was at another commit than the head.
        var last: [String: Gathered.Review] = [:]
        for review in gathered.reviews where review.state == .approved { if let by = review.by { last[by] = review } }
        for by in last.keys.sorted() where last[by]?.commit != gathered.head {
            decision.outcome.append(PROutcome(fact: .approvedBeforeHead, step: last[by].flatMap { step(ofReview: $0.id) }, by: by,
                                              commit: last[by]?.commit.map { String($0.prefix(7)) }))
        }
        let open = decisions.filter { $0.kind == .thread && $0.outcome.contains { $0.fact == .open } }.count
        if open > 0 { decision.outcome.append(PROutcome(fact: .open, lines: open)) }
        if let sha = pull.mergeCommitSha, let cited = layer.cited[sha] {
            decision.evidence.append(EvidenceDraft(step: id, at: cited.authored,
                                                   source: PRSource(kind: .git, ref: sha, read: GitReader.typed(["log", "-1", "--format=%H%x00%an%x00%aI%x00%s", String(sha.prefix(7))])),
                                                   quote: cited.subject))
        }
        decision.steps = [id]
        decisions.append(decision)
    }
}
