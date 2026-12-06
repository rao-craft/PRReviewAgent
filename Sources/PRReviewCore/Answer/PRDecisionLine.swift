//  WHAT: One decision as a row: its id, kind, who opened it, the step it opened at, the line it is about, and its
//        outcome facts.

import Foundation

public struct PRDecisionLine: Codable, Sendable, Equatable {
    public var id: Int
    public var kind: DecisionKind
    public var by: String?
    public var step: Int
    public var about: PRAbout?
    public var outcome: [OutcomeFact]

    public init(id: Int, kind: DecisionKind, by: String?, step: Int, about: PRAbout?, outcome: [OutcomeFact]) {
        self.id = id; self.kind = kind; self.by = by; self.step = step; self.about = about; self.outcome = outcome
    }
}
