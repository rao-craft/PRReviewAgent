//  WHAT: What a decision is, in mechanical words: each found by one fixed rule (its `DecisionBasis`). The order of the
//        cases is the order decisions tie-break in.

import Foundation

public enum DecisionKind: String, Codable, Sendable, CaseIterable {
    case thread, request, rewrite, drop, revert, sync, text, checks, end
}
