//  WHAT: What a link's tail or fragment names, and the units of the trail it lands in.

import Foundation

public struct PRFocus: Codable, Sendable, Equatable {
    /// The url's tail, query and fragment, as given.
    public var link: String
    public var names: LinkTarget
    public var found: Bool
    public var step: Int?
    public var decision: Int?
    public var iteration: Int?
    public var path: String?
    public var hunk: Int?
    public var line: Int?
    public var end: Int?
    public var side: Side?

    public init(link: String, names: LinkTarget, found: Bool, step: Int? = nil, decision: Int? = nil, iteration: Int? = nil,
                path: String? = nil, hunk: Int? = nil, line: Int? = nil, end: Int? = nil, side: Side? = nil) {
        self.link = link; self.names = names; self.found = found; self.step = step; self.decision = decision; self.iteration = iteration
        self.path = path; self.hunk = hunk; self.line = line; self.end = end; self.side = side
    }
}
