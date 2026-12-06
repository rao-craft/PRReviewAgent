//  WHAT: The force push that started an iteration: its step, who and when, the heads before and after, range-diff's
//        pairs and its interdiffs.

import Foundation

public struct PRRewrite: Codable, Sendable, Equatable {
    public var step: Int
    public var by: String?
    public var at: String
    public var before: String?
    public var after: String?
    public var pairs: [PRPair]
    public var interdiffs: [PRHunk]

    public init(step: Int, by: String?, at: String, before: String?, after: String?, pairs: [PRPair], interdiffs: [PRHunk]) {
        self.step = step; self.by = by; self.at = at; self.before = before; self.after = after; self.pairs = pairs; self.interdiffs = interdiffs
    }
}
