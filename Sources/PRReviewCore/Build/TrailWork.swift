//  WHAT: One build's working state: the gathered evidence, the steps once ordered and numbered, the hunk book, the
//        decisions as each rule finds them, the files and the gaps. Each group of rules is an extension in its own file
//        (`TrailWork+Steps`, `+Threads`, `+Decisions`, `+Checks`, `+Files`, `+Mentions`, `+Units`).

import Foundation

final class TrailWork {
    let gathered: Gathered
    let texts: any TextDiffing
    let runs: @Sendable (Int) async -> RunRead
    let book = HunkBook()

    /// Ordered; step id = index + 1.
    var steps: [StepDraft] = []
    /// Per step id: the hunk ids it carries, in order.
    var stepHunks: [Int: [Int]] = [:]
    /// Per step id: the anchored hunk id of each of its review comments, by comment id.
    var commentHunks: [Int: Int] = [:]
    var decisions: [DecisionDraft] = []
    var gaps: [PRGap]
    /// Per final file index: the hunk ids of its hunks.
    var finalHunks: [[Int]] = []
    /// Per step id: the mentions its text made.
    var mentions: [Int: [PRMention]] = [:]
    /// Per final path: path matches; per final hunk id: line, symbol and quote matches. Evidence per path.
    var fileSaid: [String: [PRSaid]] = [:]
    var hunkSaid: [Int: [PRSaid]] = [:]
    var fileEvidence: [String: [EvidenceDraft]] = [:]
    /// Gaps that name a decision, by its draft index, until decisions are numbered.
    var pendingGaps: [(Int, PRGap)] = []
    /// (step, thread draft index): the step whose hunk touched the thread's anchor.
    var touched: [(Int, Int)] = []
    var resolvedThreads: [Int] = []
    var anonymousThreads: [Int] = []

    init(gathered: Gathered, texts: any TextDiffing, runs: @escaping @Sendable (Int) async -> RunRead) {
        self.gathered = gathered
        self.texts = texts
        self.runs = runs
        self.gaps = gathered.gaps
    }

    var repository: String { gathered.repository }
    var layer: KeptGit { gathered.layer }
    var pullURL: String { gathered.pull.htmlUrl ?? "https://github.com/\(repository)/pull/\(gathered.number)" }

    /// Every commit of the pull request: git's, then the REST walk's.
    var prCommits: [String] { layer.prCommits + gathered.rest.map(\.commit.sha).filter { !layer.prCommits.contains($0) } }

    /// The step of a commit.
    func step(ofCommit sha: String) -> Int? {
        steps.firstIndex { ($0.kind == .commit || $0.kind == .mergeIn) && $0.commit == sha }.map { $0 + 1 }
    }

    func step(ofReview id: Int) -> Int? { steps.firstIndex { $0.kind == .review && $0.review == id }.map { $0 + 1 } }

    func step(ofPush index: Int) -> Int? { steps.firstIndex { $0.kind == .forcePush && $0.push == index }.map { $0 + 1 } }

    func draft(_ id: Int) -> StepDraft { steps[id - 1] }

    /// A commit's url on GitHub.
    func commitURL(_ sha: String) -> String { "https://github.com/\(repository)/commit/\(sha)" }

    /// A commit's message as evidence.
    func message(_ sha: String) -> EvidenceDraft? {
        guard let commit = gathered.commit(sha) else { return nil }
        let id = step(ofCommit: sha)
        return EvidenceDraft(step: id, by: id.map { draft($0).by } ?? nil, at: commit.committed,
                             source: PRSource(kind: .commit, ref: sha, url: commitURL(sha)), quote: commit.message)
    }

    /// A commit's change hunks, as a decision holds them.
    func hunks(of sha: String, role: HunkRole, paths: Set<String>? = nil) -> [PRHunk] {
        guard let id = step(ofCommit: sha) else { return [] }
        let kind: HunkKind = gathered.rest.contains { $0.commit.sha == sha } ? .rest : .change
        var out: [PRHunk] = []
        for file in gathered.change(sha) where paths == nil || paths!.contains(file.path) || paths!.contains(file.oldPath) {
            for hunk in file.hunks {
                out.append(book.hunk(book.id(kind, step: id, path: file.path, text: HunkBook.text(hunk)), role: role))
            }
        }
        return out
    }

    func addGap(_ gap: PRGap) {
        if !gaps.contains(gap) { gaps.append(gap) }
    }

    /// Cut to `limit` characters, and the length it had when cut.
    static func cut(_ text: String?, _ limit: Int) -> (String?, Int?) {
        guard let text else { return (nil, nil) }
        let line = TextDiff.lf(text)
        guard line.count > limit else { return (line, nil) }
        return (String(line.prefix(limit)), line.count)
    }

    /// The first line, at most 60 characters: a row's `said`.
    static func lead(_ text: String?) -> (String?, Int?) {
        guard let text, !text.isEmpty else { return (nil, nil) }
        let first = TextDiff.lf(text).split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? ""
        let (said, cut) = cut(first, 60)
        return (said, cut ?? (first.count < TextDiff.lf(text).count ? TextDiff.lf(text).count : nil))
    }
}
