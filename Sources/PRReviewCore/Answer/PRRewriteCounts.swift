//  WHAT: The force push that started an iteration, and range-diff's pairs counted by mark (present only when range-diff
//        ran).

import Foundation

public struct PRRewriteCounts: Codable, Sendable, Equatable {
    public var step: Int
    public var same: Int?
    public var changed: Int?
    public var dropped: Int?
    public var added: Int?

    public init(step: Int, same: Int? = nil, changed: Int? = nil, dropped: Int? = nil, added: Int? = nil) {
        self.step = step; self.same = same; self.changed = changed; self.dropped = dropped; self.added = added
    }
}
