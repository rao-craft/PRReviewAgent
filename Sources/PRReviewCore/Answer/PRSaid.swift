//  WHAT: A text that named a file or a hunk: the evidence item that quotes it, how it matched, the text matched, and
//        how many final hunks a symbol hits.

import Foundation

public struct PRSaid: Codable, Sendable, Equatable {
    public var evidence: Int
    public var match: MentionKind
    public var text: String
    public var spread: Int?

    public init(evidence: Int, match: MentionKind, text: String, spread: Int? = nil) {
        self.evidence = evidence; self.match = match; self.text = text; self.spread = spread
    }
}
