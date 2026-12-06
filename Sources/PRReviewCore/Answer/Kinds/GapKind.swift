//  WHAT: What the trail could not read, or read with less than its whole, each said as a gap rather than guessed. The
//        order of the cases is the order gaps are listed in.

import Foundation

public enum GapKind: String, Codable, Sendable, CaseIterable {
    case unserved, lost, restPatch = "rest-patch", resolutionTime = "resolution-time", runUnread = "run-unread"
    case notActions = "not-actions", deletedEdit = "deleted-edit", ghost, mergeUnknown = "merge-unknown"
    case baseRewritten = "base-rewritten", moved, differs, truncated, unstated, unanchored, anonymous
}
