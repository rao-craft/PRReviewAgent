//  WHAT: One hunk, verbatim with its `@@` line first: its id in the trail, where it came from, the step it belongs to,
//        its path, and inside a decision what it is to it; split into parts only when it is longer than a page.

import Foundation

public struct PRHunk: Codable, Sendable, Equatable {
    public var id: Int
    public var kind: HunkKind
    public var step: Int?
    public var path: String
    public var text: String
    public var role: HunkRole?
    public var part: Int?
    public var of: Int?

    public init(id: Int, kind: HunkKind, step: Int? = nil, path: String, text: String, role: HunkRole? = nil, part: Int? = nil, of: Int? = nil) {
        self.id = id; self.kind = kind; self.step = step; self.path = path; self.text = text; self.role = role; self.part = part; self.of = of
    }

    /// The same hunk with `role` set, as a decision carries it.
    public func playing(_ role: HunkRole) -> PRHunk {
        var out = self
        out.role = role
        return out
    }
}
