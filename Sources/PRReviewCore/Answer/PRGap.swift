//  WHAT: Something the trail could not read whole, named with the units it touches and the host's or tool's own words.

import Foundation

public struct PRGap: Codable, Sendable, Equatable {
    public var kind: GapKind
    public var steps: [Int]?
    public var decisions: [Int]?
    public var paths: [String]?
    public var hunks: [Int]?
    public var records: [RecordName]?
    public var looked: [SourceKind]?
    /// The host's or tool's own words, at most 240 characters.
    public var said: String?

    public init(kind: GapKind, steps: [Int]? = nil, decisions: [Int]? = nil, paths: [String]? = nil, hunks: [Int]? = nil,
                records: [RecordName]? = nil, looked: [SourceKind]? = nil, said: String? = nil) {
        self.kind = kind; self.steps = steps; self.decisions = decisions; self.paths = paths; self.hunks = hunks; self.records = records
        self.looked = looked; self.said = said
    }
}
