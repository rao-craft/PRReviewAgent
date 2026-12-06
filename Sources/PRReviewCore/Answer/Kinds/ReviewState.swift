//  WHAT: A review's verdict, as GitHub records it. A pending review is never listed.

import Foundation

public enum ReviewState: String, Codable, Sendable, CaseIterable {
    case approved, changes, commented, dismissed

    /// GitHub's word (`APPROVED`, `CHANGES_REQUESTED`, `COMMENTED`, `DISMISSED`) as this enum says it; nil for `PENDING`.
    public init?(github: String) {
        switch github.uppercased() {
        case "APPROVED": self = .approved
        case "CHANGES_REQUESTED": self = .changes
        case "COMMENTED": self = .commented
        case "DISMISSED": self = .dismissed
        default: return nil
        }
    }
}
