//  WHAT: How much the whole trail holds: main steps, minor steps, decisions, files, hunks and evidence items.

import Foundation

public struct PRCounts: Codable, Sendable, Equatable {
    public var steps: Int
    public var minor: Int
    public var decisions: Int
    public var files: Int
    public var hunks: Int
    public var evidence: Int

    public init(steps: Int, minor: Int, decisions: Int, files: Int, hunks: Int, evidence: Int) {
        self.steps = steps; self.minor = minor; self.decisions = decisions; self.files = files; self.hunks = hunks; self.evidence = evidence
    }
}
