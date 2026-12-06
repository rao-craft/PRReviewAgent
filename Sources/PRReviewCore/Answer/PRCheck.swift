//  WHAT: One check run or status on a commit: its name, how it ended, when, its Actions run, its page, and which record
//        it came from (`check` or `status`).

import Foundation

public struct PRCheck: Codable, Sendable, Equatable {
    public var name: String
    public var state: CheckConclusion
    public var at: String?
    public var run: Int?
    public var url: String?
    /// `check` or `status`.
    public var source: String

    public init(name: String, state: CheckConclusion, at: String?, run: Int?, url: String?, source: String) {
        self.name = name; self.state = state; self.at = at; self.run = run; self.url = url; self.source = source
    }
}
