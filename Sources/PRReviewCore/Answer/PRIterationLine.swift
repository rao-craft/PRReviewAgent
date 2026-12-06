//  WHAT: One pushed head as a row: its number, head, the first and last step it holds, how many commits, whether the
//        store has it, and the counts of the force push that started it.

import Foundation

public struct PRIterationLine: Codable, Sendable, Equatable {
    public var n: Int
    /// 7 hex; absent when GitHub kept no head.
    public var head: String?
    public var first: Int?
    public var last: Int?
    public var commits: Int
    public var served: Bool
    public var rewrite: PRRewriteCounts?

    public init(n: Int, head: String?, first: Int?, last: Int?, commits: Int, served: Bool, rewrite: PRRewriteCounts?) {
        self.n = n; self.head = head; self.first = first; self.last = last; self.commits = commits; self.served = served; self.rewrite = rewrite
    }
}
