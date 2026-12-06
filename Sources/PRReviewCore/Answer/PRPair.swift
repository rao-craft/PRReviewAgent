//  WHAT: One line of range-diff: the old and new commit (7 hex), how they pair, the subject, and the decision it gave.

import Foundation

public struct PRPair: Codable, Sendable, Equatable {
    public var old: String?
    public var new: String?
    public var mark: PairMark
    public var said: String
    public var decision: Int?

    public init(old: String?, new: String?, mark: PairMark, said: String, decision: Int? = nil) {
        self.old = old; self.new = new; self.mark = mark; self.said = said; self.decision = decision
    }
}
