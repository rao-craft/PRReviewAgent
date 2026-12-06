//  WHAT: The lines a decision is about. In a row, its path and first line; in the unit, its range, side, the commit it
//        was anchored on (7 hex) and GitHub's current commit for it when that differs.

import Foundation

public struct PRAbout: Codable, Sendable, Equatable {
    public var path: String
    public var line: Int
    public var end: Int?
    public var side: Side?
    public var commit: String?
    public var current: String?

    public init(path: String, line: Int, end: Int? = nil, side: Side? = nil, commit: String? = nil, current: String? = nil) {
        self.path = path; self.line = line; self.end = end; self.side = side; self.commit = commit; self.current = current
    }

    /// As a row says it: path and line.
    public var row: PRAbout { PRAbout(path: path, line: line) }
}
