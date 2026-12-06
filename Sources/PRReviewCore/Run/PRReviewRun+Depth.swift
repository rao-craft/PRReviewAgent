//  WHAT: A file's base history on request (`depth`): for each final hunk that replaced base lines, the commits before
//        the merge base that last changed those lines (G12), read once from the store and kept beside the trail file.
//        The trail file itself is never rewritten.

import Foundation

extension PRReviewRun {
    func history(of file: PRFile, depth: Int, trail: KeptTrail, file name: String, store: TrailStore) async throws -> PRFile {
        let path = store.historyPath(trailFile: name, path: file.path, depth: depth)
        var table: [String: [PRBaseCommit]] = [:]
        if let data = FileManager.default.contents(atPath: path) {
            table = try JSONRead.decode([String: [PRBaseCommit]].self, from: data, file: (path as NSString).lastPathComponent)
        } else {
            let place = store.github + "/" + trail.repository + ".git"
            guard FileManager.default.fileExists(atPath: place), let base = trail.mergeBase else {
                throw PRReviewError.call("The store at \(place) is gone: call `trail` again.")
            }
            let git = GitReader(runner: runner, store: place, limits: limits)
            for entry in file.hunks where file.status != .added {
                guard let head = DiffParse.hunkHead(entry.hunk.text.split(separator: "\n").first.map(String.init) ?? ""), head.oldCount > 0 else { continue }
                let a = head.oldStart, b = head.oldStart + head.oldCount - 1
                let output = try await git.read(["log", BaseHistory.format, "-L", "\(a),\(b):\(file.was ?? file.path)", "-n", String(depth), base],
                                                step: "G12")
                table[String(entry.hunk.id)] = BaseHistory.parse(output).map { found in
                    PRBaseCommit(commit: String(found.commit.prefix(7)), said: found.subject, by: found.author, at: Dates.day(found.at),
                                 line: a, end: b, pull: TrailWork.pullNumber(found.subject))
                }
            }
            try TrailStore.write(CanonicalJSON.data(table), to: path)
        }
        var out = file
        for index in out.hunks.indices { out.hunks[index].history = table[String(out.hunks[index].hunk.id)] ?? [] }
        return out
    }
}
