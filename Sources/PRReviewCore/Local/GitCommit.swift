//  WHAT: One commit as git's log said it: its sha, parents, author name, author and committed dates, and its whole
//        message.

import Foundation

public struct GitCommit: Codable, Sendable, Equatable {
    public var sha: String
    public var parents: [String]
    public var author: String
    public var authored: String
    public var committed: String
    public var message: String

    public init(sha: String, parents: [String], author: String, authored: String, committed: String, message: String) {
        self.sha = sha; self.parents = parents; self.author = author; self.authored = authored; self.committed = committed; self.message = message
    }

    /// The message's first line.
    public var subject: String { String(message.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false).first ?? "") }
    /// Whether the message says more than its subject.
    public var hasBody: Bool { message.split(separator: "\n").count > 1 }
    public var isMerge: Bool { parents.count > 1 }
}
