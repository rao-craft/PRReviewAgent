//  WHAT: The fixed rule that found a decision.

import Foundation

public enum DecisionBasis: String, Codable, Sendable, CaseIterable {
    case thread, changesRequested = "changes-requested", blame, fixup, rangeDiff = "range-diff", fold
    case revertMessage = "revert-message", revertPatch = "revert-patch", rebase, mergeIn = "merge-in", title, body, base
    case transition, rerun, merged, closed
}
