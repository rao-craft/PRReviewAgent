//  WHAT: G2's log read: `git log --reverse --topo-order --format=%H%x00%P%x00%an%x00%aI%x00%cI%x00%B%x1e <range>`, one
//        commit a record.

import Foundation

public enum CommitLog {
    /// The format G2 asks for.
    public static let format = "--format=%H%x00%P%x00%an%x00%aI%x00%cI%x00%B%x1e"

    /// Each commit the output holds, in its order.
    public static func parse(_ output: String) throws -> [GitCommit] {
        var commits: [GitCommit] = []
        for chunk in output.components(separatedBy: "\u{1e}") {
            let record = chunk.drop { $0 == "\n" }
            guard !record.isEmpty else { continue }
            let fields = record.components(separatedBy: "\u{0}")
            guard fields.count >= 6 else { throw PRReviewFault("git log answered a record of \(fields.count) fields: \(record.prefix(80))") }
            let message = fields[5...].joined(separator: "\u{0}").trimmingCharacters(in: .newlines)
            commits.append(GitCommit(sha: fields[0], parents: fields[1].split(separator: " ").map(String.init), author: fields[2],
                                     authored: fields[3], committed: fields[4], message: message))
        }
        return commits
    }
}
