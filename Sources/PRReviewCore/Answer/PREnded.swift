//  WHAT: How the pull request ended: when, by whom, how, and the commit it left on the base.

import Foundation

public struct PREnded: Codable, Sendable, Equatable {
    /// `YYYY-MM-DD`.
    public var at: String
    public var by: String?
    public var how: EndHow
    /// The merge commit, 7 hex.
    public var commit: String?

    public init(at: String, by: String?, how: EndHow, commit: String?) { self.at = at; self.by = by; self.how = how; self.commit = commit }
}
