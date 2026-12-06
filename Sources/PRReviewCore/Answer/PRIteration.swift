//  WHAT: One pushed head in full: its head, the base and merge base it was read against, whether the store has it, every
//        step it holds (minor kinds included), its commits, and the force push that started it with range-diff's pairs
//        and interdiffs.

import Foundation

public struct PRIteration: Codable, Sendable, Equatable {
    public var n: Int
    /// 40 hex; absent when GitHub kept no head.
    public var head: String?
    public var base: String
    public var mergeBase: String?
    public var served: Bool
    public var steps: [PRStepLine]
    public var commits: [PRCommitLine]
    public var rewrite: PRRewrite?

    public init(n: Int, head: String?, base: String, mergeBase: String?, served: Bool, steps: [PRStepLine], commits: [PRCommitLine],
                rewrite: PRRewrite?) {
        self.n = n; self.head = head; self.base = base; self.mergeBase = mergeBase; self.served = served; self.steps = steps
        self.commits = commits; self.rewrite = rewrite
    }
}
