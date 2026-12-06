//  WHAT: A commit of the base that wrote lines a hunk replaced: its sha (7 hex), subject, git author name, date, the
//        lines, and the pull request its subject names.

import Foundation

public struct PRBaseCommit: Codable, Sendable, Equatable {
    public var commit: String
    public var said: String
    public var by: String
    /// `YYYY-MM-DD`.
    public var at: String
    public var line: Int
    public var end: Int
    public var pull: Int?

    public init(commit: String, said: String, by: String, at: String, line: Int, end: Int, pull: Int?) {
        self.commit = commit; self.said = said; self.by = by; self.at = at; self.line = line; self.end = end; self.pull = pull
    }
}
