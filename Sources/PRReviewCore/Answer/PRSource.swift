//  WHAT: Where a piece of evidence was read: the record's kind and its id, its page, and for a git read the command as
//        typed (without `-C` and `-c`).

import Foundation

public struct PRSource: Codable, Sendable, Equatable {
    public var kind: SourceKind
    public var ref: String
    public var url: String?
    public var read: String?

    public init(kind: SourceKind, ref: String, url: String? = nil, read: String? = nil) {
        self.kind = kind; self.ref = ref; self.url = url; self.read = read
    }
}
