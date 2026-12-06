//  WHAT: One inline comment of a review: where it is anchored, what it said, its page, the hunk it is anchored in, its
//        thread's decision, and whether it is a reply.

import Foundation

public struct PRReviewComment: Codable, Sendable, Equatable {
    public var path: String
    public var line: Int?
    public var end: Int?
    public var side: Side
    public var said: String
    public var url: String
    public var hunk: Int
    public var decision: Int?
    public var reply: Bool?

    public init(path: String, line: Int?, end: Int?, side: Side, said: String, url: String, hunk: Int, decision: Int?, reply: Bool?) {
        self.path = path; self.line = line; self.end = end; self.side = side; self.said = said; self.url = url; self.hunk = hunk
        self.decision = decision; self.reply = reply
    }
}
