//  WHAT: The records GitAgent's `history` writes, by GitAgent's names (`records[].name`), each a file of that name.

import Foundation

public enum RecordName: String, Codable, Sendable, CaseIterable {
    case pull, commits, files, reviews, reviewComments = "review-comments", issueComments = "issue-comments", header
    case timeline, timelineRest = "timeline-rest", threads, edits, checks, unservedCommits = "unserved-commits"

    /// The file `history` writes it to.
    public var file: String { rawValue + ".json" }
}
