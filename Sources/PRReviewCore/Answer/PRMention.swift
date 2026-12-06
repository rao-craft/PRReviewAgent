//  WHAT: A literal match in a step's text: how it matched, the text matched, and the step, path or hunk it names, with
//        how many final hunks a symbol hits.

import Foundation

public struct PRMention: Codable, Sendable, Equatable {
    public var match: MentionKind
    public var text: String
    public var step: Int?
    public var path: String?
    public var hunk: Int?
    public var spread: Int?

    public init(match: MentionKind, text: String, step: Int? = nil, path: String? = nil, hunk: Int? = nil, spread: Int? = nil) {
        self.match = match; self.text = text; self.step = step; self.path = path; self.hunk = hunk; self.spread = spread
    }
}
