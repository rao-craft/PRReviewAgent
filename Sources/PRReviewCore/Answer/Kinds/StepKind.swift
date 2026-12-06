//  WHAT: What a step of the trail is: the main kinds, listed in a `trail` answer's `steps`, and the minor ones, counted
//        there and listed only in an `iteration` answer. The order of the cases is the order steps tie-break in.

import Foundation

public enum StepKind: String, Codable, Sendable, CaseIterable {
    case opened, commit, forcePush = "force-push", mergeIn = "merge-in", review, comment, title, body, base, draft, ready
    case dismissed, merged, closed, reopened
    case request, unrequest, label, unlabel, assign, unassign, milestone, demilestone, reference
    case commitReference = "commit-reference", link, unlink, branchDeleted = "branch-deleted"
    case branchRestored = "branch-restored", basePush = "base-push", autoMerge = "auto-merge", autoMergeOff = "auto-merge-off"
    case other

    /// Whether a `trail` answer lists it among `steps`.
    public var main: Bool {
        switch self {
        case .opened, .commit, .forcePush, .mergeIn, .review, .comment, .title, .body, .base, .draft, .ready, .dismissed, .merged,
             .closed, .reopened:
            return true
        default:
            return false
        }
    }

    /// Where steps at the same time sort: opened, force-push, commit, merge-in, review, comment, then the rest in
    /// declared order, then merged and closed.
    public var order: Int {
        let first: [StepKind] = [.opened, .forcePush, .commit, .mergeIn, .review, .comment]
        if let index = first.firstIndex(of: self) { return index }
        if self == .merged { return 1_000 }
        if self == .closed { return 1_001 }
        return 10 + (Self.allCases.firstIndex(of: self) ?? 0)
    }
}
