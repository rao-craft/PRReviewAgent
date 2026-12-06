//  WHAT: What became of a decision, in closed words, in the order they happened.

import Foundation

public enum OutcomeFact: String, Codable, Sendable, CaseIterable {
    case replied, touched, outdated, resolved, open, approved, requestedAgain = "requested-again", dismissed, pushed
    case noPush = "no-push", rewritten, removed, folded, gone, survives, reverted, restored, clean, conflicts, changed
    case passed, failing, rerun, merged, squashed, rebased, unknown, closed, approvedBeforeHead = "approved-before-head"
}
