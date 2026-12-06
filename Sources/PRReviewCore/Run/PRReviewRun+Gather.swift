//  WHAT: The records read by how `history` read GitHub (signed in: the GraphQL header, timeline, threads and edits;
//        anonymously: the REST timeline, reviews and comments), the moved and whole checks, which shas the store
//        serves (an unserved head walked through `unserved-commits.json`), the base point, and the heads and the heads
//        force pushes put in place: everything a build reads, and the git layer's plan.

import Foundation

extension PRReviewRun {
    func gather(view: GitHistoryView, history: GitHistoryView.History, access: GitHistoryView.Access, repository: String, number: Int,
                pull: PullRecord, head: String, records: RecordFiles, git: GitReader) async throws -> (Gathered, GitLayer.Plan) {
        let signedIn = [.gh, .token].contains(ReadAs(rawValue: access.readAs ?? ""))
        var gaps: [PRGap] = []

        // Records, by mode.
        var events: [TimelineItem] = []
        var pushed: [TimelineItem] = []
        var reviews: [Gathered.Review] = []
        var comments: [Gathered.Comment] = []
        var header: HeaderRecord?
        var threads: [ThreadsRecord.Thread]?
        var edits: EditsRecord?
        if signedIn {
            header = try records.read(.header, as: HeaderRecord.self)
            threads = try records.read(.threads, as: ThreadsRecord.self)?.items ?? []
            edits = try records.read(.edits, as: EditsRecord.self)
            for item in try records.read(.timeline, as: TimelineRecord.self)?.items ?? [] {
                switch item.role {
                case .step: events.append(item)
                case .pushed: pushed.append(item)
                case .review:
                    guard let id = item.databaseId else { continue }
                    reviews.append(Gathered.Review(id: id, node: item.id, by: item.author, state: item.state.flatMap(ReviewState.init(github:)),
                                                   body: TextDiff.lf(item.body ?? ""), at: item.at ?? "", commit: item.reviewCommit, url: item.url))
                case .issueComment:
                    guard let id = item.databaseId else { continue }
                    comments.append(Gathered.Comment(id: id, node: item.id, by: item.author, body: TextDiff.lf(item.body ?? ""), at: item.at ?? "",
                                                     url: item.url))
                case .skipped: continue
                }
            }
            // Counted only, against the timeline.
            var counted: [String] = []
            if let listed = try records.read(.reviews, as: ReviewsRecord.self)?.items.count, listed != reviews.count {
                counted.append("reviews.json \(listed), timeline \(reviews.count)")
            }
            if let listed = try records.read(.issueComments, as: IssueCommentsRecord.self)?.items.count, listed != comments.count {
                counted.append("issue-comments.json \(listed), timeline \(comments.count)")
            }
            if !counted.isEmpty { gaps.append(PRGap(kind: .differs, said: counted.joined(separator: "; "))) }
        } else {
            for item in try records.read(.timelineRest, as: TimelineRestRecord.self)?.items ?? [] {
                switch item.role {
                case .step: events.append(item)
                case .pushed: pushed.append(item)
                default: continue
                }
            }
            for review in try records.read(.reviews, as: ReviewsRecord.self)?.items ?? [] {
                reviews.append(Gathered.Review(id: review.id, node: nil, by: review.user?.login, state: review.state.flatMap(ReviewState.init(github:)),
                                               body: TextDiff.lf(review.body ?? ""), at: review.submittedAt ?? "", commit: review.commitId, url: review.htmlUrl))
            }
            for comment in try records.read(.issueComments, as: IssueCommentsRecord.self)?.items ?? [] {
                comments.append(Gathered.Comment(id: comment.id, node: comment.nodeId, by: comment.user?.login, body: TextDiff.lf(comment.body ?? ""),
                                                 at: comment.createdAt ?? "", url: comment.htmlUrl))
            }
        }
        let reviewComments = try records.read(.reviewComments, as: ReviewCommentsRecord.self)?.items ?? []
        let commits = try records.read(.commits, as: CommitsRecord.self)?.items ?? []
        let checks = try records.read(.checks, as: ChecksRecord.self)
        let unserved = try records.read(.unservedCommits, as: UnservedCommitsRecord.self)?.items ?? []
        let files = try records.read(.files, as: FilesRecord.self)
        var logins: [String: String] = [:]
        for commit in commits { if let login = commit.author?.login { logins[commit.sha] = login } }

        let pushes = events.filter { $0.kind == .forcePush }.enumerated().map { Gathered.Push(item: $0.element, index: $0.offset + 1) }

        // Moved: the timeline's newest head and commits.json's last must both be H.
        let newest = (events.filter { $0.kind == .forcePush } + pushed).last.flatMap(\.after)
        let last = commits.last?.sha
        if (newest != nil && newest != head) || (last != nil && last != head) {
            gaps.append(PRGap(kind: .moved, said: "pull.json head \(head), timeline \(newest ?? "none"), commits.json \(last ?? "none")"))
        }

        // Whole or not.
        for record in history.records ?? [] where record.complete == false {
            guard let name = RecordName(rawValue: record.name) else { continue }
            let total = record.total.map { " of \($0)" } ?? ""
            let cap = record.cap.map { ", cap \($0)" } ?? ""
            gaps.append(PRGap(kind: .truncated, records: [name], said: "\(record.name): \(record.count ?? 0)\(total)\(cap)"))
        }
        if let closing = header?.closingIssuesReferences, let total = closing.totalCount, total > (closing.nodes?.count ?? 0) {
            gaps.append(PRGap(kind: .truncated, records: [.header], said: "closingIssuesReferences: \(closing.nodes?.count ?? 0) of \(total)"))
        }
        let anonymous = (history.unread ?? []).filter { $0.why == "anonymous" }.compactMap { RecordName(rawValue: $0.record) }
        if !anonymous.isEmpty { gaps.append(PRGap(kind: .anonymous, records: anonymous)) }

        // Served.
        let base = pull.base?.sha
        let merge = pull.mergeCommitSha ?? history.pull?.merged?.sha
        var asked: [String] = pushes.flatMap { [$0.item.before, $0.item.after] }.compactMap { $0 } + [head]
        if let base { asked.append(base) }
        if let merge { asked.append(merge) }
        var served: Set<String> = []
        for sha in Set(asked) where try await git.has(sha) { served.insert(sha) }
        for sha in asked where !served.contains(sha) && !gaps.contains(where: { $0.said?.contains(sha) == true }) {
            let entry = (history.unfetched ?? []).first { $0.sha == sha }
            gaps.append(PRGap(kind: entry?.why == "no-sha" ? .lost : .unserved, said: entry?.said ?? "\(sha) is not in the store"))
        }
        if signedIn, pushes.contains(where: { $0.item.before == nil }) {
            let entry = (history.unfetched ?? []).first { $0.why == "no-sha" && $0.sha == nil }
            gaps.append(PRGap(kind: .lost, said: entry?.said))
        }

        // Heads, and the REST walk for an unserved one.
        let heads: [String?] = pushes.isEmpty ? [head] : pushes.map(\.item.before) + [head]
        var rest: [Gathered.RestCommit] = []
        for (index, sha) in heads.enumerated() {
            guard let sha, !served.contains(sha) else { continue }
            var next: String? = sha
            var seen: Set<String> = []
            while let current = next, !served.contains(current), seen.insert(current).inserted {
                next = nil
                guard let item = unserved.first(where: { $0.sha == current }) else { break }
                guard item.status == 200, let commit = item.commit else {
                    gaps.append(PRGap(kind: .lost, said: item.message ?? "GitHub answered \(item.status) for \(current)"))
                    break
                }
                let inner = commit.commit
                let parents = (commit.parents ?? []).map(\.sha)
                var gitFiles: [GitFile] = []
                var unpatched: [String] = []
                for file in commit.files ?? [] {
                    guard let patch = file.patch else { unpatched.append(file.filename); continue }
                    let status = FileStatus(rawValue: file.status ?? "modified") ?? .modified
                    gitFiles.append(GitFile(path: file.filename, was: file.previousFilename, status: status, hunks: Self.hunks(patch)))
                }
                if !unpatched.isEmpty { gaps.append(PRGap(kind: .restPatch, paths: unpatched)) }
                rest.insert(Gathered.RestCommit(commit: GitCommit(sha: current, parents: parents, author: inner?.author?.name ?? "",
                                                                  authored: inner?.author?.date ?? "", committed: inner?.committer?.date ?? inner?.author?.date ?? "",
                                                                  message: TextDiff.lf(inner?.message ?? "")),
                                                files: gitFiles, unpatched: unpatched, iteration: index + 1), at: 0)
                next = parents.first
            }
        }

        // B0.
        let mergeKind = history.pull?.merged?.kind
        var b0: String
        if mergeKind == "merge", let merge, served.contains(merge) {
            b0 = try await git.read(["rev-parse", merge + "^1"], step: "base").trimmingCharacters(in: .whitespacesAndNewlines)
        } else if let base, served.contains(base) {
            b0 = base
        } else {
            let ref = "refs/history/\(number)/base"
            b0 = try await git.read(["rev-parse", ref], step: "base").trimmingCharacters(in: .whitespacesAndNewlines)
            gaps.append(PRGap(kind: .baseRewritten, said: "base.sha \(base ?? "none") is not in the store; the base is read from \(ref)"))
        }
        if history.pull?.state == "merged" || pull.merged == true, mergeKind == nil || mergeKind == "unknown" {
            var said = "git's `history` could not tell how the pull request was merged"
            if let merge, served.contains(merge) {
                said = try await git.read(["log", "-1", "--format=%s", merge], step: "G10").trimmingCharacters(in: .whitespacesAndNewlines)
            }
            gaps.append(PRGap(kind: .mergeUnknown, said: said))
        }

        let afters = pushes.map(\.item.after)
        let plan = GitLayer.Plan(base: b0, merge: merge.flatMap { served.contains($0) ? $0 : nil }, heads: heads, afters: afters, served: served)
        let gathered = Gathered(repository: repository, number: number, history: history, access: access, pull: pull, signedIn: signedIn,
                                header: header, events: events, pushes: pushes, reviews: reviews, comments: comments,
                                reviewComments: reviewComments, threads: threads, edits: edits, logins: logins, checks: checks, rest: rest,
                                files: files, layer: KeptGit(key: plan.key, base: b0, merge: plan.merge), heads: heads, head: head, gaps: gaps)
        return (gathered, plan)
    }

    /// A REST `patch` (hunks with no file header) as hunks.
    static func hunks(_ patch: String) -> [GitHunk] {
        var out: [GitHunk] = []
        var lines: [String] = []
        func close() {
            guard let first = lines.first, var hunk = DiffParse.hunkHead(first) else { return }
            hunk.text = lines.joined(separator: "\n")
            out.append(hunk)
        }
        for line in TextDiff.lf(patch).split(separator: "\n", omittingEmptySubsequences: false).map(String.init) {
            if line.hasPrefix("@@") { close(); lines = [line] } else if !lines.isEmpty { lines.append(line) }
        }
        close()
        return out
    }
}
