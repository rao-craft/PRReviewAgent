//  WHAT: One decision in full: its kind and the rule that found it, who opened it and where, the lines it is about, its
//        outcome facts with the steps that show them, its evidence quoted, its hunks, the decisions linked to it, and
//        every step it spans.

import Foundation

public struct PRDecision: Codable, Sendable, Equatable {
    public var id: Int
    public var kind: DecisionKind
    public var basis: DecisionBasis
    public var by: String?
    public var step: Int
    public var url: String?
    public var about: PRAbout?
    public var outcome: [PROutcome]
    public var evidence: [PREvidence]
    public var hunks: [PRHunk]
    public var links: [PRLink]
    public var steps: [Int]

    public init(id: Int, kind: DecisionKind, basis: DecisionBasis, by: String?, step: Int, url: String?, about: PRAbout?,
                outcome: [PROutcome], evidence: [PREvidence], hunks: [PRHunk], links: [PRLink], steps: [Int]) {
        self.id = id; self.kind = kind; self.basis = basis; self.by = by; self.step = step; self.url = url; self.about = about
        self.outcome = outcome; self.evidence = evidence; self.hunks = hunks; self.links = links; self.steps = steps
    }
}
