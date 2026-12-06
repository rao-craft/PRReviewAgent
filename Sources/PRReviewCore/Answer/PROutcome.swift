//  WHAT: One outcome fact of a decision, with the step, login, hunk, commit or line count that shows it.

import Foundation

public struct PROutcome: Codable, Sendable, Equatable {
    public var fact: OutcomeFact
    public var step: Int?
    public var by: String?
    public var hunk: Int?
    /// 7 hex.
    public var commit: String?
    public var lines: Int?

    public init(fact: OutcomeFact, step: Int? = nil, by: String? = nil, hunk: Int? = nil, commit: String? = nil, lines: Int? = nil) {
        self.fact = fact; self.step = step; self.by = by; self.hunk = hunk; self.commit = commit; self.lines = lines
    }
}
