//  WHAT: One quote, whole and verbatim (CRLF read as LF), with the step, login and time it belongs to and the record it
//        was read from; split into parts only when it is longer than a page.

import Foundation

public struct PREvidence: Codable, Sendable, Equatable {
    public var id: Int
    public var step: Int?
    public var by: String?
    public var at: String?
    public var source: PRSource
    public var quote: String
    public var part: Int?
    public var of: Int?

    public init(id: Int, step: Int? = nil, by: String? = nil, at: String? = nil, source: PRSource, quote: String, part: Int? = nil,
                of: Int? = nil) {
        self.id = id; self.step = step; self.by = by; self.at = at; self.source = source; self.quote = quote; self.part = part; self.of = of
    }
}
