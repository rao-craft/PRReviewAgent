//  WHAT: `prreview-git/1`: the parsed results of G1–G9 for one set of heads and one base, kept beside the trails of a
//        pull request so a rebuild for a new comment runs no blame, range-diff or patch-id again. Keyed by the base, the
//        merge commit, the iteration heads and the heads force pushes put in place.

import Foundation

public struct KeptGit: Codable, Sendable, Equatable {
    /// One range of commits read with G2: an iteration's `M_j..H_j`, or a force push's `M'_j..A_j`.
    public struct Range: Codable, Sendable, Equatable {
        public var head: String?
        public var mergeBase: String?
        public var served: Bool
        /// In `--reverse --topo-order`.
        public var commits: [String]

        public init(head: String?, mergeBase: String?, served: Bool, commits: [String]) {
            self.head = head; self.mergeBase = mergeBase; self.served = served; self.commits = commits
        }
    }

    /// What G4 and G5 read for force push j (index from 0).
    public struct Push: Codable, Sendable, Equatable {
        public var rangeDiff: RangeDiff?
        /// `git diff -M -U0 H_j A_j`.
        public var rewrite: [GitFile]?
        /// Per dropped commit: whether its patch reverse-applies on `A_j`.
        public var folds: [String: Fold]

        public init(rangeDiff: RangeDiff? = nil, rewrite: [GitFile]? = nil, folds: [String: Fold] = [:]) {
            self.rangeDiff = rangeDiff; self.rewrite = rewrite; self.folds = folds
        }
    }

    /// G5's answer for one dropped commit.
    public struct Fold: Codable, Sendable, Equatable {
        public var folded: Bool
        /// Its added lines (trimmed, non-blank) still found verbatim in `A_j`.
        public var survives: Int

        public init(folded: Bool, survives: Int) { self.folded = folded; self.survives = survives }
    }

    /// G7's patch ids of a commit.
    public struct PatchIDs: Codable, Sendable, Equatable {
        public var forward: String?
        public var reverse: String?

        public init(forward: String?, reverse: String?) { self.forward = forward; self.reverse = reverse }
    }

    /// G6: who wrote a range a commit removed.
    public struct Origin: Codable, Sendable, Equatable {
        public var path: String
        public var line: Int
        public var end: Int
        public var runs: [Blame.Run]

        public init(path: String, line: Int, end: Int, runs: [Blame.Run]) { self.path = path; self.line = line; self.end = end; self.runs = runs }
    }

    /// G8 and G9: the final diff, its counts, and for each hunk the PR commits that shaped it and the base commits that
    /// wrote what it replaced.
    public struct Final: Codable, Sendable, Equatable {
        public struct Count: Codable, Sendable, Equatable {
            public var additions: Int
            public var deletions: Int
            public init(additions: Int, deletions: Int) { self.additions = additions; self.deletions = deletions }
        }
        public var mergeBase: String
        public var head: String
        public var files: [GitFile]
        /// By path.
        public var counts: [String: Count]
        /// By `<file index>:<hunk index>`.
        public var shaping: [String: [Blame.Run]]
        public var writers: [String: [Blame.Run]]

        public init(mergeBase: String, head: String, files: [GitFile] = [], counts: [String: Count] = [:], shaping: [String: [Blame.Run]] = [:],
                    writers: [String: [Blame.Run]] = [:]) {
            self.mergeBase = mergeBase; self.head = head; self.files = files; self.counts = counts; self.shaping = shaping; self.writers = writers
        }

        public static func key(_ file: Int, _ hunk: Int) -> String { "\(file):\(hunk)" }
    }

    public var format: String
    public var key: String
    /// `B0`.
    public var base: String
    /// The merge commit, when the store has it.
    public var merge: String?
    public var iterations: [Range]
    public var afters: [Range]
    public var commits: [String: GitCommit]
    /// Per commit: its own change (`diff-tree -p`), or a merge's first-parent change.
    public var changes: [String: [GitFile]]
    /// Per merge: `show --remerge-diff`'s files; empty is clean.
    public var resolutions: [String: [GitFile]]
    public var pushes: [Push]
    public var patchIDs: [String: PatchIDs]
    public var origins: [String: [Origin]]
    public var final: Final?
    /// Commits outside the pull request a trail quotes (a reverted base commit, the merge commit), by full sha.
    public var cited: [String: GitCommit]

    public init(key: String, base: String, merge: String?, iterations: [Range] = [], afters: [Range] = [], commits: [String: GitCommit] = [:],
                changes: [String: [GitFile]] = [:], resolutions: [String: [GitFile]] = [:], pushes: [Push] = [],
                patchIDs: [String: PatchIDs] = [:], origins: [String: [Origin]] = [:], final: Final? = nil, cited: [String: GitCommit] = [:]) {
        format = "prreview-git/1"
        self.key = key; self.base = base; self.merge = merge; self.iterations = iterations; self.afters = afters; self.commits = commits
        self.changes = changes; self.resolutions = resolutions; self.pushes = pushes; self.patchIDs = patchIDs; self.origins = origins
        self.final = final; self.cited = cited
    }

    /// The iteration (1-based) that holds `sha` first: its own range, or the force push before it that put it in place.
    public func iteration(of sha: String) -> Int? {
        for index in iterations.indices {
            if iterations[index].commits.contains(sha) { return index + 1 }
            if index > 0, index - 1 < afters.count, afters[index - 1].commits.contains(sha) { return index + 1 }
        }
        return nil
    }

    /// Every commit of the pull request, current or replaced, in the order its iterations hold them.
    public var prCommits: [String] {
        var seen: Set<String> = []
        var out: [String] = []
        for index in iterations.indices {
            let ranges = [index > 0 && index - 1 < afters.count ? afters[index - 1].commits : [], iterations[index].commits]
            for sha in ranges.flatMap({ $0 }) where seen.insert(sha).inserted { out.append(sha) }
        }
        return out
    }
}
