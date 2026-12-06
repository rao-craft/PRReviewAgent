//  WHAT: G1–G9 on the store, in order, into `KeptGit`: merge bases, each iteration's commits, each commit's change (a
//        merge's remerge-diff and first-parent change), range-diff and the rewrite diff per force push, the fold check
//        per dropped commit, who wrote each removed range, patch ids both ways, and the final diff with who shaped each
//        hunk and who wrote what it replaced. Local and read-only: every command goes through `GitReader`.

import Foundation

public struct GitLayer: Sendable {
    public let git: GitReader
    /// `<support>/scratch`: the fold check's index and work tree. Nothing is written in the store.
    public let scratch: String

    public init(git: GitReader, scratch: String) { self.git = git; self.scratch = scratch }

    /// The heads and bases a layer is read for.
    public struct Plan: Sendable, Equatable {
        /// `B0`.
        public var base: String
        /// The merge commit, when the store has it.
        public var merge: String?
        /// `H_1…H_K`: nil for a head GitHub kept none of, or the store lacks.
        public var heads: [String?]
        /// `A_1…A_m`: nil likewise.
        public var afters: [String?]
        /// Shas of `heads` and `afters` the store has.
        public var served: Set<String>

        public init(base: String, merge: String?, heads: [String?], afters: [String?], served: Set<String>) {
            self.base = base; self.merge = merge; self.heads = heads; self.afters = afters; self.served = served
        }

        /// `sha256("base B0\nmerge m\nheads …\nafters …")`, first 12 hex; an unserved head is marked `-`.
        public var key: String {
            func said(_ sha: String?) -> String { sha.map { served.contains($0) ? $0 : "-" + $0 } ?? "" }
            let text = "base \(base)\nmerge \(merge ?? "")\nheads \(heads.map(said).joined(separator: ","))\nafters \(afters.map(said).joined(separator: ","))"
            return String(Digest.sha256(text).prefix(12))
        }
    }

    public func read(_ plan: Plan) async throws -> KeptGit {
        var layer = KeptGit(key: plan.key, base: plan.base, merge: plan.merge)
        func served(_ sha: String?) -> String? { sha.flatMap { plan.served.contains($0) ? $0 : nil } }

        // G1, G2: merge bases and each range's commits.
        for head in plan.heads {
            layer.iterations.append(try await range(plan.base, served(head), head: head, into: &layer))
        }
        for after in plan.afters {
            layer.afters.append(try await range(plan.base, served(after), head: after, into: &layer))
        }

        // G3: each commit's change, kept as printed for G5 and G7.
        let commits = layer.prCommits
        var printed: [String: String] = [:]
        for sha in commits {
            guard let commit = layer.commits[sha] else { continue }
            if commit.isMerge {
                let remerge = try await git.read(["show", "--remerge-diff", "--no-ext-diff", "--no-textconv", "--format=", sha], step: "G3")
                layer.resolutions[sha] = DiffParse.parse(remerge)
                let first = try await git.read(["diff", "-M", "-U3", "--no-ext-diff", "--no-textconv", commit.parents[0], sha], step: "G3")
                layer.changes[sha] = DiffParse.parse(first)
            } else {
                let output = try await change(sha)
                printed[sha] = output
                layer.changes[sha] = DiffParse.parse(output)
            }
        }

        // G4, G5: range-diff and the rewrite diff per force push, and the fold check per dropped commit.
        for (index, after) in plan.afters.enumerated() {
            var push = KeptGit.Push()
            let before = index < layer.iterations.count ? layer.iterations[index] : nil
            let put = layer.afters[index]
            if let before, before.served, put.served, let headBefore = before.head, let baseBefore = before.mergeBase,
               let headAfter = after, let baseAfter = put.mergeBase {
                let output = try await git.read(["range-diff", "--no-color", "--creation-factor=60", "--no-ext-diff", "--no-textconv",
                                                 "\(baseBefore)..\(headBefore)", "\(baseAfter)..\(headAfter)"], step: "G4")
                let pairs = try RangeDiff.parse(output, old: before.commits, new: put.commits)
                push.rangeDiff = pairs
                push.rewrite = DiffParse.parse(try await git.read(["diff", "-M", "-U0", "--no-ext-diff", "--no-textconv", headBefore, headAfter],
                                                                  step: "G4"))
                for pair in pairs.pairs where pair.mark == .dropped {
                    guard let dropped = pair.old, layer.commits[dropped]?.isMerge == false else { continue }
                    let patch = printed[dropped] == nil ? try await change(dropped) : printed[dropped]!
                    push.folds[dropped] = try await fold(patch, onto: headAfter, files: layer.changes[dropped] ?? [])
                }
            }
            layer.pushes.append(push)
        }

        // G6: who wrote each range a commit removed, within its iteration.
        for sha in commits {
            guard let commit = layer.commits[sha], !commit.isMerge, let parent = commit.parents.first,
                  let iteration = layer.iteration(of: sha) else { continue }
            guard let base = mergeBase(of: sha, iteration: iteration, in: layer), base != parent else { continue }
            // A parent the base already holds leaves nothing to blame inside the iteration.
            let inside = try await git.result(["merge-base", "--is-ancestor", parent, base], step: "G6")
            if inside.status == 0 { continue }
            var origins: [KeptGit.Origin] = []
            for file in layer.changes[sha] ?? [] where file.status != .added && !file.binary {
                for hunk in file.hunks {
                    for range in Self.runs(hunk.removed) {
                        let output = try await git.read(["blame", "--porcelain", "-L", "\(range.lowerBound),\(range.upperBound)",
                                                         "\(base)..\(parent)", "--", file.oldPath], step: "G6")
                        let runs = Blame.parse(output)
                        if !runs.isEmpty { origins.append(KeptGit.Origin(path: file.oldPath, line: range.lowerBound, end: range.upperBound, runs: runs)) }
                    }
                }
            }
            if !origins.isEmpty { layer.origins[sha] = origins }
        }

        // G7: patch ids both ways.
        for sha in commits {
            guard let commit = layer.commits[sha], !commit.isMerge else { continue }
            let patch = printed[sha] == nil ? try await change(sha) : printed[sha]!
            let forward = PatchID.parse(try await git.read(["patch-id", "--stable"], step: "G7", input: patch))
            let reverse = try await git.read(["diff-tree", "-p", "-R", "-M", "-U3", "--no-commit-id", "--no-ext-diff", "--no-textconv", sha], step: "G7")
            layer.patchIDs[sha] = KeptGit.PatchIDs(forward: forward, reverse: PatchID.parse(try await git.read(["patch-id", "--stable"], step: "G7", input: reverse)))
        }

        // G8, G9: the final diff, against the last iteration's merge base.
        if let last = layer.iterations.last, last.served, let head = last.head, let base = last.mergeBase {
            var final = KeptGit.Final(mergeBase: base, head: head)
            final.files = DiffParse.parse(try await git.read(["diff", "-M", "-U3", "--no-ext-diff", "--no-textconv", base, head], step: "G8"))
            let numstat = try await git.read(["diff", "-M", "--numstat", "--no-ext-diff", "--no-textconv", base, head], step: "G8")
            final.counts = Self.numstat(numstat, files: final.files)
            let pr = Set(commits)
            for (f, file) in final.files.enumerated() where !file.binary {
                for (h, hunk) in file.hunks.enumerated() {
                    let key = KeptGit.Final.key(f, h)
                    if hunk.newCount > 0 {
                        let output = try await git.read(["blame", "--porcelain", "-L", "\(hunk.newStart),\(hunk.newStart + hunk.newCount - 1)",
                                                         "\(base)..\(head)", "--", file.path], step: "G9")
                        final.shaping[key] = Blame.parse(output).filter { pr.contains($0.commit) }
                    }
                    if hunk.oldCount > 0, file.status != .added {
                        let output = try await git.read(["blame", "--porcelain", "--root", "-L", "\(hunk.oldStart),\(hunk.oldStart + hunk.oldCount - 1)",
                                                         base, "--", file.oldPath], step: "G9")
                        final.writers[key] = Blame.parse(output)
                    }
                }
            }
            layer.final = final
        }

        // Commits outside the pull request the trail quotes: the merge commit, a reverted base commit.
        var cite: [String] = plan.merge.map { [$0] } ?? []
        for sha in commits {
            guard let message = layer.commits[sha]?.message, let target = Self.reverted(message),
                  !commits.contains(where: { $0.hasPrefix(target) }) else { continue }
            cite.append(target)
        }
        for target in cite {
            let result = try await git.result(["log", "-1", "--format=%H%x00%an%x00%aI%x00%s", target], step: "cited")
            guard result.status == 0 else { continue }
            let fields = result.out.trimmingCharacters(in: .newlines).components(separatedBy: "\u{0}")
            guard fields.count >= 4 else { continue }
            layer.cited[fields[0]] = GitCommit(sha: fields[0], parents: [], author: fields[1], authored: fields[2], committed: fields[2],
                                               message: fields[3...].joined(separator: "\u{0}"))
        }
        return layer
    }

    /// G1 and G2 for a range ending at `head`, when the store has it; its commits go into `layer`.
    func range(_ base: String, _ served: String?, head: String?, into layer: inout KeptGit) async throws -> KeptGit.Range {
        guard let served else { return KeptGit.Range(head: head, mergeBase: nil, served: false, commits: []) }
        let mergeBase = try await git.read(["merge-base", base, served], step: "G1").trimmingCharacters(in: .whitespacesAndNewlines)
        let log = try await self.log(mergeBase, served)
        for commit in log { layer.commits[commit.sha] = commit }
        return KeptGit.Range(head: served, mergeBase: mergeBase, served: true, commits: log.map(\.sha))
    }

    /// G2 for `base..head`.
    func log(_ base: String, _ head: String) async throws -> [GitCommit] {
        try CommitLog.parse(try await git.read(["log", "--reverse", "--topo-order", CommitLog.format, "\(base)..\(head)"], step: "G2"))
    }

    /// G3 for a commit that is not a merge.
    func change(_ sha: String) async throws -> String {
        try await git.read(["diff-tree", "-p", "-M", "-U3", "--no-commit-id", "--no-ext-diff", "--no-textconv", sha], step: "G3")
    }

    /// G5: whether a commit's patch reverse-applies on `head`, and how many of its added lines `head` still holds.
    func fold(_ patch: String, onto head: String, files: [GitFile]) async throws -> KeptGit.Fold {
        let index = scratch + "/fold.index", tree = scratch + "/tree"
        try FileManager.default.createDirectory(atPath: tree, withIntermediateDirectories: true)
        try? FileManager.default.removeItem(atPath: index)
        let environment = ["GIT_INDEX_FILE": index]
        _ = try await git.read(["--work-tree=\(tree)", "read-tree", head], step: "G5", environment: environment)
        let check = try await git.result(["--work-tree=\(tree)", "apply", "--cached", "--check", "-R"], step: "G5", input: patch,
                                         environment: environment)
        try? FileManager.default.removeItem(atPath: index)
        if check.status == 0 { return KeptGit.Fold(folded: true, survives: 0) }
        var survives = 0
        for file in files where file.status != .deleted && !file.binary {
            let shown = try await git.result(["show", "\(head):\(file.path)"], step: "G5")
            guard shown.status == 0 else { continue }
            let present = Set(shown.out.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) })
            for hunk in file.hunks {
                for line in hunk.addedText.map({ $0.trimmingCharacters(in: .whitespaces) }) where !line.isEmpty && present.contains(line) {
                    survives += 1
                }
            }
        }
        return KeptGit.Fold(folded: false, survives: survives)
    }

    /// The merge base a commit's own iteration was read against.
    func mergeBase(of sha: String, iteration: Int, in layer: KeptGit) -> String? {
        let index = iteration - 1
        if index < layer.iterations.count, layer.iterations[index].commits.contains(sha) { return layer.iterations[index].mergeBase }
        if index > 0, index - 1 < layer.afters.count { return layer.afters[index - 1].mergeBase }
        return nil
    }

    /// Consecutive numbers as closed ranges.
    static func runs(_ numbers: [Int]) -> [ClosedRange<Int>] {
        var out: [ClosedRange<Int>] = []
        for number in numbers.sorted() {
            if let last = out.last, last.upperBound + 1 == number { out[out.count - 1] = last.lowerBound...number } else { out.append(number...number) }
        }
        return out
    }

    /// `--numstat` by path; a rename's line names its new path as the diff does.
    static func numstat(_ output: String, files: [GitFile]) -> [String: KeptGit.Final.Count] {
        var out: [String: KeptGit.Final.Count] = [:]
        let lines = output.split(separator: "\n").map(String.init)
        for (index, line) in lines.enumerated() {
            let fields = line.split(separator: "\t", maxSplits: 2).map(String.init)
            guard fields.count == 3 else { continue }
            let path = index < files.count ? files[index].path : fields[2]
            out[path] = KeptGit.Final.Count(additions: Int(fields[0]) ?? 0, deletions: Int(fields[1]) ?? 0)
        }
        return out
    }

    /// The commit a message says it reverts (`This reverts commit <7–40 hex>`), as written.
    public static func reverted(_ message: String) -> String? {
        guard let range = message.range(of: #"This reverts commit [0-9a-f]{7,40}"#, options: .regularExpression) else { return nil }
        return String(message[range].split(separator: " ").last ?? "")
    }
}
